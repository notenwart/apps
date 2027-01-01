<!-- SPDX-License-Identifier: MIT -->
# notenwart_bridge

Builds the app's native library (`rust/`) with Flutter on every platform – a build hook, `hook/build.dart`, with the
builder of `kernoid_bridge` – and keeps values in the Android Keystore for kernoid's `KeyStore` (`KeyStorePlugin.java`,
a copy of `kernoid_native`'s, as kernoid asks of a program with a native library of its own). The licences of what is in
the library come with `kernoid_bridge`: `rust/` takes nothing that is not in there.
