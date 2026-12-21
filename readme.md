# FlexNavigator

## Сборка и проверка

- `make dist` собирает FlexNavigator через SjASMPlus и создаёт архив `distrib/flexnavigator-<версия>.zip`. Для упаковки нужен `zip`.
- `make run` использует mtools для создания дискеты `build/fn.img` и подключает её в MAME как диск `B:`. После загрузки DSS запустите `B:\FN\FN.EXE`.
- Под Windows проект также можно собрать скриптом `MAKE_loader.BAT`.

По умолчанию `make run` использует BIOS `v3.06` и ищет ROM и системный CHD в соседнем каталоге `../mame_images/mame_release_v306_25.05.2025`. Исполняемый файл эмулятора, пути к ROM и CHD можно задать через `MAME`, `MAME_ROMPATH` и `DSS_IMAGE`. Дополнительные параметры эмулятора передаются через `MAME_ARGS`.
