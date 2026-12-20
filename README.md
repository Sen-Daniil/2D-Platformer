# 2D Platformer

Двумерная игра на Godot 4 с игровой логикой на GDScript.

## Статический анализ

`gdlint` проверяет синтаксис и правила оформления GDScript без запуска игры. Проверка охватывает игровые скрипты в `2d-platformer/scn` и тесты в `2d-platformer/test`.

Из корня репозитория один раз установи анализатор в отдельное окружение Python.

```powershell
$lintEnvironment = Join-Path $env:LOCALAPPDATA '2D-Platformer/gdtoolkit-4.8.0'
python -m venv $lintEnvironment
& (Join-Path $lintEnvironment 'Scripts/python.exe') -m pip install -r requirements-lint.txt
```

Для проверки выполни в PowerShell.

```powershell
$lintEnvironment = Join-Path $env:LOCALAPPDATA '2D-Platformer/gdtoolkit-4.8.0'
& (Join-Path $lintEnvironment 'Scripts/gdlint.exe') 2d-platformer/scn 2d-platformer/test
```

В выводе указаны файл, номер строки и правило. Код завершения `0` означает, что проверка прошла. Если есть замечания, анализатор возвращает ненулевой код.

## HTML-отчёт

[Отчёт качества кода](code_quality_report.html) создан Godot-плагином [GDScript Linter 3.3.0](https://github.com/graydwarf/godot-gdscript-linter/releases/tag/v3.3.0) по папкам `scn` и `test`. В отчёте можно фильтровать замечания по файлу и правилу.

Для скрипта игрока и единого файла тестов зафиксированы текущие размеры. Если файлы вырастут, анализатор снова выдаст предупреждение. В тестах числовые значения служат входными данными и ожидаемыми результатами, а вывод в консоль показывает результаты проверок. Исключения для этих правил и количества тестовых методов действуют только в файле тестов.
