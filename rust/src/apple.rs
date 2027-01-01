// SPDX-License-Identifier: MIT
//! What SQLite calls instead of `fstatfs` (`.cargo/config.toml`): Apple wants a reason for that function, and none on its list
//! is what SQLite does with it. SQLite asks whether a file is on a FAT drive, to work around an old fault of those.

use std::ffi::c_int;

/// Says that the file is on no file system SQLite knows by name, without asking the system. An app's own folder is never on
/// a FAT drive on iOS.
///
/// # Safety
///
/// `about` is null or points to a `statfs` that may be written.
#[unsafe(no_mangle)]
unsafe extern "C" fn notenwart_fstatfs(_file: c_int, about: *mut libc::statfs) -> c_int {
    if about.is_null() {
        return -1;
    }
    // SAFETY: the caller's promise; all zeros is a `statfs`, whose names are then empty.
    unsafe { about.write_bytes(0, 1) };
    0
}

#[cfg(test)]
mod tests {
    use rusqlite::Connection;

    #[test]
    fn sqlite_keeps_a_file_without_asking_for_its_file_system() {
        let path = std::env::temp_dir().join(format!("notenwart-{}.sqlite", std::process::id()));
        let _ = std::fs::remove_file(&path);
        let open = || Connection::open(&path).unwrap();
        open().execute_batch("PRAGMA journal_mode = WAL; CREATE TABLE t (a); INSERT INTO t VALUES (7)").unwrap();
        let kept: i64 = open().query_row("SELECT a FROM t", [], |row| row.get(0)).unwrap();
        assert_eq!(kept, 7);
        let without: bool = open()
            .query_row("SELECT sqlite_compileoption_used('ENABLE_LOCKING_STYLE=0')", [], |row| row.get(0))
            .unwrap();
        assert!(without, "the flags of .cargo/config.toml have not reached SQLite");
        std::fs::remove_file(&path).unwrap();
    }
}
