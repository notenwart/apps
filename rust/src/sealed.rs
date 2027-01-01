// SPDX-License-Identifier: MIT
//! A sealed file: kernoid's sealing in segments (`kernoid_crypt::seal::chunks`) in a file of its own. It is `NWS1`, a
//! nonce of 19 bytes, and the segments of 64 KiB, each with its tag. The magic and what the file is – which part, in which
//! version – are bound in, so that one file does not open in the place of another.
//!
//! It is written piece by piece, so that a download never lies readable on the disk nor whole in memory.

use std::fs::File;
use std::io::{self, Read as _, Write as _};
use std::path::Path;

use kernoid_crypt::seal::{
    Key, TAG_LEN,
    chunks::{Chunks, NONCE_PREFIX_LEN},
};

const MAGIC: &[u8; 4] = b"NWS1";
const SEGMENT: usize = 64 * 1024;
const SEALED: u64 = (SEGMENT + TAG_LEN) as u64;
const HEADER: usize = MAGIC.len() + NONCE_PREFIX_LEN;

/// Why a sealed file is of no use.
#[derive(Debug)]
pub enum Error {
    /// The disk is full, the file is gone, or the system does not let the app.
    File,
    /// It was sealed with another key or as something else, was changed, or is not whole.
    Unsealable,
}

impl From<io::Error> for Error {
    fn from(_: io::Error) -> Self {
        Self::File
    }
}

/// What every segment is bound to.
fn bound(about: &str) -> Vec<u8> {
    [MAGIC, about.as_bytes()].concat()
}

/// A nonce nobody used before: from the same source as kernoid's keys.
fn prefix() -> Result<[u8; NONCE_PREFIX_LEN], Error> {
    let random = Key::random().map_err(|_| Error::File)?;
    Ok(std::array::from_fn(|i| random.as_bytes()[i]))
}

/// A file that is being written.
#[derive(Debug)]
pub struct Writer {
    file: File,
    chunks: Chunks,
    about: Vec<u8>,
    waiting: Vec<u8>,
}

impl Writer {
    pub fn create(path: &Path, key: &Key, about: &str) -> Result<Self, Error> {
        let prefix = prefix()?;
        let mut file = File::create(path)?;
        file.write_all(&[&MAGIC[..], &prefix].concat())?;
        Ok(Self { file, chunks: Chunks::new(key, prefix), about: bound(about), waiting: Vec::new() })
    }

    pub fn write(&mut self, piece: &[u8]) -> Result<(), Error> {
        self.waiting.extend_from_slice(piece);
        // A full segment waits until something follows it: the last one is sealed as the last.
        let mut done = 0;
        while self.waiting.len() - done > SEGMENT {
            let segment = &self.waiting[done..done + SEGMENT];
            let sealed = self.chunks.seal_next(&self.about, segment).map_err(|_| Error::Unsealable)?;
            self.file.write_all(&sealed)?;
            done += SEGMENT;
        }
        self.waiting.drain(..done);
        Ok(())
    }

    /// Seals the end and waits until all of it is on the disk.
    pub fn finish(mut self) -> Result<(), Error> {
        let sealed = self.chunks.seal_last(&self.about, &self.waiting).map_err(|_| Error::Unsealable)?;
        self.file.write_all(&sealed)?;
        self.file.sync_all()?;
        Ok(())
    }
}

/// Opens a file as a whole, in memory.
pub fn read(path: &Path, key: &Key, about: &str) -> Result<Vec<u8>, Error> {
    let mut file = File::open(path)?;
    let size = file.metadata()?.len();
    let mut left = size.checked_sub(HEADER as u64).ok_or(Error::Unsealable)?;
    let mut header = [0; HEADER];
    file.read_exact(&mut header)?;
    let (magic, prefix) = header.split_at(MAGIC.len());
    if magic != MAGIC {
        return Err(Error::Unsealable);
    }
    let prefix = prefix.try_into().map_err(|_| Error::Unsealable)?;
    let (about, mut chunks) = (bound(about), Chunks::new(key, prefix));
    let mut opened = Vec::with_capacity(usize::try_from(left).map_err(|_| Error::Unsealable)?);
    let mut segment = vec![0; SEGMENT + TAG_LEN];
    while left > SEALED {
        file.read_exact(&mut segment)?;
        opened.extend(chunks.open_next(&about, &segment).map_err(|_| Error::Unsealable)?);
        left -= SEALED;
    }
    segment.truncate(left as usize);
    file.read_exact(&mut segment)?;
    opened.extend(chunks.open_last(&about, &segment).map_err(|_| Error::Unsealable)?);
    Ok(opened)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn folder(name: &str) -> std::path::PathBuf {
        let folder = std::env::temp_dir().join(format!("notenwart-sealed-{name}-{}", std::process::id()));
        std::fs::create_dir_all(&folder).unwrap();
        folder
    }

    fn write(path: &Path, key: &Key, about: &str, bytes: &[u8], piece: usize) {
        let mut writer = Writer::create(path, key, about).unwrap();
        for piece in bytes.chunks(piece) {
            writer.write(piece).unwrap();
        }
        writer.finish().unwrap();
    }

    fn unsealable(result: Result<Vec<u8>, Error>) -> bool {
        matches!(result, Err(Error::Unsealable))
    }

    #[test]
    fn comes_back_at_every_length_and_in_any_pieces() {
        let folder = folder("lengths");
        let path = folder.join("a");
        let key = Key::random().unwrap();
        for length in [0, 1, SEGMENT - 1, SEGMENT, SEGMENT + 1, 2 * SEGMENT, 3 * SEGMENT + 7] {
            let bytes: Vec<u8> = (0..length).map(|i| (i % 251) as u8).collect();
            for piece in [1000, SEGMENT, usize::MAX] {
                write(&path, &key, "a part", &bytes, piece);
                assert!(read(&path, &key, "a part").unwrap() == bytes, "{length} in pieces of {piece}");
            }
        }
        std::fs::remove_dir_all(folder).unwrap();
    }

    #[test]
    fn says_nothing_and_opens_only_as_what_it_is() {
        let folder = folder("bound");
        let path = folder.join("a");
        let key = Key::random().unwrap();
        let bytes = b"%PDF a march".repeat(20_000);
        write(&path, &key, "a part", &bytes, 4096);
        let sealed = std::fs::read(&path).unwrap();
        assert!(!sealed.windows(4).any(|w| w == b"%PDF"));
        assert!(unsealable(read(&path, &Key::random().unwrap(), "a part")));
        assert!(unsealable(read(&path, &key, "another part")));
        // The same content is never the same file.
        let other = folder.join("b");
        write(&other, &key, "a part", &bytes, 4096);
        assert_ne!(std::fs::read(&other).unwrap(), sealed);
        std::fs::remove_dir_all(folder).unwrap();
    }

    #[test]
    fn what_was_changed_or_cut_off_is_refused() {
        let folder = folder("changed");
        let path = folder.join("a");
        let key = Key::random().unwrap();
        write(&path, &key, "a part", &vec![7; 2 * SEGMENT + 100], SEGMENT);
        let sealed = std::fs::read(&path).unwrap();
        for position in [0, 5, HEADER, HEADER + SEGMENT + TAG_LEN, sealed.len() - 1] {
            let mut changed = sealed.clone();
            changed[position] ^= 1;
            std::fs::write(&path, changed).unwrap();
            assert!(unsealable(read(&path, &key, "a part")), "byte {position}");
        }
        for length in [0, 3, HEADER, HEADER + SEGMENT + TAG_LEN, HEADER + 2 * (SEGMENT + TAG_LEN), sealed.len() - 1] {
            std::fs::write(&path, &sealed[..length]).unwrap();
            assert!(unsealable(read(&path, &key, "a part")), "{length} bytes");
        }
        std::fs::write(&path, b"%PDF-1.7, as an early version of the app kept it").unwrap();
        assert!(unsealable(read(&path, &key, "a part")));
        std::fs::remove_dir_all(&folder).unwrap();
        assert!(matches!(read(&path, &key, "a part"), Err(Error::File)));
        assert!(matches!(Writer::create(&path, &key, "a part"), Err(Error::File)));
    }

    /// The format, by a file kept here: what is on a device has to open with the next version of the app.
    #[test]
    fn the_format_stays() {
        let folder = folder("format");
        let path = folder.join("a");
        let key = Key::from_bytes([3; 32]);
        let kept = kernoid_codec::hex::decode(include_str!("../tests/sealed.hex").trim()).unwrap();
        std::fs::write(&path, kept).unwrap();
        assert_eq!(read(&path, &key, "a part").unwrap(), b"%PDF kept");
        std::fs::remove_dir_all(folder).unwrap();
    }
}
