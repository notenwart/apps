// SPDX-License-Identifier: MIT
//! The native library of notenwart's app (kernoid's KPR 0008, 21): kernoid's bridge comes along as a dependency – its
//! generated API is the one Dart calls – and notenwart's part is the program `notenwart` in it, registered when the library
//! loads ([`kernoid_programs`]).

#[cfg(target_vendor = "apple")]
mod apple;
mod program;
mod sealed;

use std::sync::Arc;

pub use kernoid_bridge;

/// Registers notenwart's part – `loadKernoid(library: 'notenwart_bridge')` calls it once.
#[unsafe(no_mangle)]
pub extern "C" fn kernoid_programs() {
    kernoid_bridge::program::register("notenwart", Arc::new(program::Notenwart::default()));
}
