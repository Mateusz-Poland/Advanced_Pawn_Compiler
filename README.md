# Advanced Pawn Compiler 3.11.5o

Компилятор Pawn и дизассемблер AMX для проектов SA-MP. Эта сборка основана на APC 3.11.4. Основные изменения касаются скорости компиляции больших модов. Макросы версии — `__Pawn = 779` и `__PawnBuild = 5`.

[Изменения по версиям](CHANGELOG.md) · [Замеры](benchmarks/README.md) · [Тесты](checks/README.md) · [Лицензия](LICENSE)

## Установка в Pawno

1. Закройте Pawno. Сохраните копии старых файлов компилятора.
2. Скопируйте `pawncc.exe`, `pawnc.dll` и `pawndisasm.exe` из `bin` в папку `pawno` своего проекта. EXE и DLL должны быть из одного выпуска.
3. Оставьте свои `include` и `pawn.cfg`. Для отладки с CrashDetect используйте `-d2`. Пересоберите мод и проверьте версию в окне компиляции.

Для разовой проверки можно оставить Pawno как есть. Пример для PowerShell из корня APC с выводом в отдельный файл.

```powershell
$project = 'D:\server'
.\bin\pawncc.exe "$project\gamemodes\main.pwn" '-p' "-i$project\gamemodes" "-i$project\pawno\include" '-d2' '-omain-test.amx'
.\bin\pawndisasm.exe main-test.amx main-test.lst
```

`-p` отключает автоматическое подключение `default.inc`. При запуске из другой папки укажите также нужные параметры своего `pawn.cfg`. Например, `'-;+'` включает обязательные точки с запятой.

## Отладочная информация

В заголовке AMX под число записей таблицы строк отведено 16 бит. На большом моде привязок к исходнику может быть больше 65 535. С версии 3.11.4 APC записывает всю таблицу в формате, который понимает CrashDetect 4.21. Для SFS 2.9.6 с `-d2` сохранились все 134 737 записей. Править исходник мода для этого не нужно.

Старые программы, читающие только 16-битный счётчик, могут неверно разобрать длинную таблицу. Для остальных таблиц, включая символы, предел по-прежнему составляет 65 535 записей на таблицу. Если блок невозможно записать целиком, компилятор выдаст warning 240. Номер строки рядом с этим предупреждением указывает, где закончилась компиляция.

## Сборка под Windows

Понадобятся Visual Studio или Build Tools, компоненты «Разработка классических приложений на C++», MSVC x86/x64 и Windows SDK. Готовые программы для Pawno собираются под x86.

| Команда | Действие |
| --- | --- |
| `build.bat` | Собрать релиз в `bin` |
| `build.bat test` | Перед обновлением `bin` выполнить проверки APC в PowerShell 7 |
| `build.bat profile` | Собрать версию с замерами времени по этапам компиляции |
| `build.bat help` | Показать справку |

Откройте `cmd` в папке APC и запустите нужную команду. Если автоматический поиск MSVC не сработал, используйте **x86 Native Tools Command Prompt**. При отсутствии `rc.exe` проверьте установку Windows SDK, при отсутствии `pwsh.exe` установите PowerShell 7 для тестов. Если не копируется DLL, закройте Pawno и проверьте права на запись. Подробный журнал лежит в `build\build.log`. После профилирования снова запустите обычную сборку.

## Linux и macOS

В архиве лежат отдельные консольные сборки `pawncc` и `pawndisasm`. Они собраны с помощью Zig 0.14.0 на Windows. Компиляция и линковка прошли для всех трёх платформ. Запуск на Linux и macOS пока не проверен.

| Система | Каталог |
| --- | --- |
| Linux x86-64 с glibc | `bin/x86_64-linux-gnu` |
| macOS на Apple Silicon | `bin/aarch64-macos` |
| macOS на Intel | `bin/x86_64-macos` |

Пример для Linux из корня комплекта. На Mac подставьте соответствующий каталог.

```sh
tools=bin/x86_64-linux-gnu
chmod +x "$tools/pawncc" "$tools/pawndisasm"
"$tools/pawncc" checks/loop.pwn -p -d2 -oloop.amx
"$tools/pawndisasm" loop.amx loop.lst
```

Для сборки из исходников нужны компилятор C, CMake и система сборки, например Make или Ninja. На macOS подойдут Xcode Command Line Tools и CMake.

```sh
cmake -S source/compiler -B build/native -DCMAKE_BUILD_TYPE=Release
cmake --build build/native --parallel
ctest --test-dir build/native --output-on-failure
cmake --install build/native --prefix "$PWD/build/install"
```

CMake устанавливает программы в `bin`, библиотеку в `lib`, заголовки Pawn в `include` внутри выбранного каталога. При переносе такой сборки сохраняйте их расположение. Для SA-MP укажите `-i/path/to/pawno/include` и проверьте регистр имён файлов.

## Исходники

APC — модифицированная версия компилятора Pawn от ITB CompuPhase. В основе этой ветки — работы [Zeex](https://github.com/Zeex/pawn) и [pawn-lang](https://github.com/pawn-lang/compiler).

`source/compiler` содержит компилятор, `source/amx` — виртуальную машину и код чтения отладочных таблиц. В `doc` лежат руководства Pawn. В `doc/history` сохранены материалы прежних выпусков и авторов. Примеры языка находятся в `examples`.
