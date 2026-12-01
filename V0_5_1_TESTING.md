# Ручне приймання v0.5.1

Виконувати у своїй Omarchy-сесії; agent перевіряв Qt offscreen, не live Hyprland.

```bash
cd ~/omarchy-sidebar
~/.local/bin/omarchy-sidebar stop
./install.sh --install-deps
~/.local/bin/omarchy-sidebar start
~/.local/bin/omarchy-sidebar version
```

1. Перевірте старі pins/pages/icons/commands/coordinates, Z/F10 та збережені стилі.
2. Відкрийте програму: повний слабкий фон. Hover сильніший із тонкою рамкою;
   keyboard selection найсильніший із рамкою2px. Іконки не перефарбовані, смужки немає.
   Перевірте show/color/інтенсивність і попередні launch modes/Shift launch.
3. Line+text і text-only: шрифти6/14/24/48, spacing0/12, довгі назви й fractional position.
   Текст видимий, візуальні проміжки не перекривають icons, JSON cells не змінилися.
4. Для чотирьох сторін змініть blockSpacing0/48/128; міжблокові auto/user lines
   посередині gap. Length100% займає повну dimension блоку. Auto off/dedup працюють.
5. Над кожним числовим полем (grid/style/behavior/separator/opacity) крутіть колесо,
   у тому числі на min/max: змінюється параметр, сторінка не прокручується.
6. Horizontal main/editor: звичайне колесо й trackpad scroll-ять contentX, Shift
   перемикає pages без content scroll. Vertical normal wheel лишається vertical.
7. F10 → Close/WM close → F10 повторіть5 разів. Вікно відновлюється також із minimized
   й іншого workspace. Уже відкрита чернетка зберігається, дубльованих вікон немає.
8. Вимкніть/увімкніть зовнішню рамку: width/color й icon positions збережені.
   Save/restart/reinstall зберігає всі параметри, keys та assets.

За збою: `omarchy-sidebar status`, `omarchy-sidebar logs --follow`, `hyprctl configerrors`.
Не публікуйте raw journal із приватними commands. Очікувана версія0.5.1.
