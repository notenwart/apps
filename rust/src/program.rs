// SPDX-License-Identifier: MIT
//! notenwart's part of the native library as kernoid's program `notenwart`: Dart names a method and gives its arguments as
//! JSON; the answer is JSON too – or the bytes themselves. A failure is one word, which Dart knows (`lib/app/sealed.dart`).

use std::collections::HashMap;
use std::hash::Hash;
use std::path::PathBuf;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};

use kernoid_bridge::api::kernoid::Kernoid;
use kernoid_bridge::pdf::{self, Document, Picture};
use kernoid_bridge::program::{Program, Reply};
use kernoid_crypt::seal::Key;
use serde::Deserialize;
use serde::de::DeserializeOwned;
use serde_json::{Value, json};

use crate::sealed::{self, Writer};

/// What Dart holds by a number, until it gives it back.
#[derive(Debug, Default)]
pub struct Notenwart(Arc<Held>);

#[derive(Debug, Default)]
struct Held {
    last: AtomicU64,
    writers: Mutex<HashMap<u64, Writer>>,
    scores: Mutex<HashMap<u64, Arc<Document>>>,
    pictures: Mutex<HashMap<u64, Picture>>,
}

/// A sealed file: where it is, what it is, and its key.
#[derive(Deserialize)]
struct Place {
    path: PathBuf,
    about: String,
    key: String,
}

impl Place {
    fn key(&self) -> Result<Key, String> {
        Key::from_hex(&self.key).map_err(|_| "unsealable".to_owned())
    }

    fn read(&self) -> Result<Vec<u8>, String> {
        sealed::read(&self.path, &self.key()?, &self.about).map_err(word)
    }
}

#[derive(Deserialize)]
struct Id {
    id: u64,
}

#[derive(Deserialize)]
struct Page {
    id: u64,
    page: usize,
    width: u32,
}

fn word(error: sealed::Error) -> String {
    match error {
        sealed::Error::File => "file",
        sealed::Error::Unsealable => "unsealable",
    }
    .to_owned()
}

/// As Dart's `PdfError` has them.
fn pdf_word(error: pdf::Error) -> String {
    match error {
        pdf::Error::Unreadable => "unreadable",
        pdf::Error::Password => "password",
        pdf::Error::TooLarge => "tooLarge",
        pdf::Error::TooSlow => "tooSlow",
        pdf::Error::Closed => "closed",
        pdf::Error::Failed => "failed",
        pdf::Error::Busy => "busy",
    }
    .to_owned()
}

fn given<T: DeserializeOwned>(input: &[u8]) -> Result<T, String> {
    serde_json::from_slice(input).map_err(|_| "arguments".to_owned())
}

fn lock<K: Eq + Hash, V>(map: &Mutex<HashMap<K, V>>) -> MutexGuard<'_, HashMap<K, V>> {
    map.lock().unwrap_or_else(|e| e.into_inner())
}

const DONE: Value = Value::Null;

impl Held {
    fn id(&self) -> u64 {
        self.last.fetch_add(1, Ordering::Relaxed) + 1
    }

    /// Writes a piece: its file's number in 8 bytes, the lowest first, and then the piece.
    fn write(&self, input: &[u8]) -> Result<Value, String> {
        let (id, piece) = input.split_first_chunk::<8>().ok_or("arguments")?;
        let id = u64::from_le_bytes(*id);
        // Nobody else waits for the disk meanwhile. After a failure the file is of no use, and is not put back.
        let mut writer = lock(&self.writers).remove(&id).ok_or("closed")?;
        writer.write(piece).map_err(word)?;
        lock(&self.writers).insert(id, writer);
        Ok(DONE)
    }

    fn open(&self, place: Place) -> Result<Value, String> {
        let score = Document::new(place.read()?).map_err(pdf_word)?;
        let sizes: Vec<f32> = score.sizes().iter().flat_map(|(width, height)| [*width, *height]).collect();
        let id = self.id();
        lock(&self.scores).insert(id, Arc::new(score));
        Ok(json!({ "id": id, "sizes": sizes }))
    }

    /// Draws a page. Its pixels stay here, where Dart reads them, until it gives the picture back.
    fn draw(&self, Page { id, page, width }: Page) -> Result<Value, String> {
        let score = lock(&self.scores).get(&id).cloned().ok_or("closed")?;
        let picture = score.draw(page, width).map_err(pdf_word)?;
        let id = self.id();
        let answer = json!({
            "id": id,
            "address": for_dart(picture.pixels.as_ptr().expose_provenance()),
            "width": picture.width,
            "height": picture.height,
            "incomplete": picture.missing.fonts || picture.missing.images || picture.missing.parts,
        });
        lock(&self.pictures).insert(id, picture);
        Ok(answer)
    }

    fn answer(&self, method: &str, input: &[u8]) -> Result<Vec<u8>, String> {
        let answer = match method {
            "key" => {
                let key = Key::random().map_err(|_| "file".to_owned())?;
                json!(kernoid_codec::hex::encode(key.as_bytes()))
            }
            "create" => {
                let place: Place = given(input)?;
                let writer = Writer::create(&place.path, &place.key()?, &place.about).map_err(word)?;
                let id = self.id();
                lock(&self.writers).insert(id, writer);
                json!(id)
            }
            "write" => self.write(input)?,
            "finish" => {
                let Id { id } = given(input)?;
                let writer = lock(&self.writers).remove(&id).ok_or("closed")?;
                writer.finish().map_err(word)?;
                DONE
            }
            // Whoever gives a file up deletes it.
            "give_up" => {
                lock(&self.writers).remove(&given::<Id>(input)?.id);
                DONE
            }
            "read" => return given::<Place>(input)?.read(),
            "open" => self.open(given(input)?)?,
            "draw" => self.draw(given(input)?)?,
            "free" => {
                lock(&self.pictures).remove(&given::<Id>(input)?.id);
                DONE
            }
            "close" => {
                // What is being drawn stops; nothing is drawn after that.
                if let Some(score) = lock(&self.scores).remove(&given::<Id>(input)?.id) {
                    score.close();
                }
                DONE
            }
            _ => return Err(format!("notenwart has no method {method}")),
        };
        serde_json::to_vec(&answer).map_err(|e| e.to_string())
    }
}

/// An address as Dart counts: its whole numbers have a sign. Android marks what it gives out in the topmost bits; as a number
/// without a sign that is too large for Dart, which reads it from JSON as a fraction.
fn for_dart(address: usize) -> i64 {
    address as i64
}

impl Program for Notenwart {
    fn call<'a>(&'a self, _account: Option<&'a Kernoid>, method: &'a str, input: Vec<u8>) -> Reply<'a> {
        let (held, method) = (self.0.clone(), method.to_owned());
        // Disks are waited for, and pages take their time: not on the threads that answer.
        Box::pin(async move {
            tokio::task::spawn_blocking(move || held.answer(&method, &input)).await.map_err(|_| "failed".to_owned())?
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_address_of_android_is_a_number_to_dart() {
        let marked = 0xb400_007a_1234_5678_u64 as usize;
        assert_eq!(json!(for_dart(marked)).to_string(), "-5476376622591093128");
        assert_eq!(for_dart(marked) as usize, marked);
    }

    async fn ask(program: &Notenwart, method: &str, input: Value) -> Result<Value, String> {
        let answer = program.call(None, method, serde_json::to_vec(&input).unwrap()).await?;
        Ok(serde_json::from_slice(&answer).unwrap())
    }

    async fn keep(program: &Notenwart, place: &Value, bytes: &[u8]) {
        let id = ask(program, "create", place.clone()).await.unwrap().as_u64().unwrap();
        for piece in bytes.chunks(100) {
            program.call(None, "write", [&id.to_le_bytes()[..], piece].concat()).await.unwrap();
        }
        ask(program, "finish", json!({ "id": id })).await.unwrap();
    }

    /// One empty page, 200 by 100 points, as small as a PDF can be; its table of objects is found again by reading it.
    const PAGE: &[u8] = b"%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n\
        2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n\
        3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 100]>>endobj\n\
        trailer<</Root 1 0 R>>\n%%EOF";

    #[tokio::test]
    async fn a_score_is_drawn_from_a_sealed_file() {
        let program = Notenwart::default();
        let path = std::env::temp_dir().join(format!("notenwart-program-{}", std::process::id()));
        let key = ask(&program, "key", json!(null)).await.unwrap();
        assert_ne!(key, ask(&program, "key", json!(null)).await.unwrap());
        let place = json!({ "path": path, "about": "a part", "key": key });
        keep(&program, &place, PAGE).await;
        let read = program.call(None, "read", serde_json::to_vec(&place).unwrap()).await.unwrap();
        assert_eq!(read, PAGE);

        let score = ask(&program, "open", place.clone()).await.unwrap();
        assert_eq!(score["sizes"], json!([200.0, 100.0]));
        let page = json!({ "id": score["id"], "page": 0, "width": 400 });
        let picture = ask(&program, "draw", page.clone()).await.unwrap();
        assert_eq!((picture["width"].as_u64(), picture["height"].as_u64()), (Some(400), Some(200)));
        assert_eq!(picture["incomplete"], json!(false));
        let id = picture["id"].as_u64().unwrap();
        assert_eq!(lock(&program.0.pictures)[&id].pixels.len(), 400 * 200 * 4);
        ask(&program, "free", json!({ "id": id })).await.unwrap();
        assert!(lock(&program.0.pictures).is_empty());
        ask(&program, "close", json!({ "id": score["id"] })).await.unwrap();
        assert_eq!(ask(&program, "draw", page).await, Err("closed".into()));
        assert!(lock(&program.0.scores).is_empty());

        keep(&program, &place, b"not a PDF").await;
        assert_eq!(ask(&program, "open", place.clone()).await, Err("unreadable".into()));
        let mut other = place.clone();
        other["key"] = json!("00".repeat(32));
        assert_eq!(ask(&program, "open", other).await, Err("unsealable".into()));
        std::fs::remove_file(&path).unwrap();
        assert_eq!(ask(&program, "open", place).await, Err("file".into()));
    }

    #[tokio::test]
    async fn what_was_given_up_is_not_written_to() {
        let program = Notenwart::default();
        let path = std::env::temp_dir().join(format!("notenwart-given-up-{}", std::process::id()));
        let place = json!({ "path": path, "about": "", "key": "00".repeat(32) });
        let id = ask(&program, "create", place).await.unwrap().as_u64().unwrap();
        ask(&program, "give_up", json!({ "id": id })).await.unwrap();
        assert_eq!(program.call(None, "write", id.to_le_bytes().to_vec()).await, Err("closed".into()));
        assert_eq!(ask(&program, "finish", json!({ "id": id })).await, Err("closed".into()));
        std::fs::remove_file(path).unwrap();
    }
}
