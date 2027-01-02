// SPDX-License-Identifier: MIT
// A program that comes in the app's package, beside the app: where it is, and the texts that come with it. `scripts/program.sh`
// puts it there. Nothing here knows which program it is, so that kernoid's kit can take it over.

import 'dart:io';

class ProgramBeside {
  const ProgramBeside(this.program, this.texts);

  final File program;

  /// Its licence, the licences of what is in it, and where its source is.
  final Directory texts;

  /// The program [name] if the package has it; `null` if not – on a phone, or in an app that was built without.
  ///
  /// In an app of macOS it is in `Contents/Helpers`, where it is signed as a part of the app, and the texts are in
  /// `Contents/Resources/<name>`. Elsewhere both are in the folder `program` beside the app.
  static ProgramBeside? find(String name, {String? app}) {
    final folder = File(app ?? Platform.resolvedExecutable).parent;
    String at(Directory base, String first, String second) => [base.path, first, second].join(Platform.pathSeparator);
    final found = Platform.isMacOS
        ? ProgramBeside(File(at(folder.parent, 'Helpers', name)), Directory(at(folder.parent, 'Resources', name)))
        : ProgramBeside(
            File(at(folder, 'program', Platform.isWindows ? '$name.exe' : name)),
            Directory([folder.path, 'program'].join(Platform.pathSeparator)),
          );
    return found.program.existsSync() ? found : null;
  }
}
