# Ручне приймання каруселей та керування

Автоматичні Qt offscreen тести не підтверджують compositor focus, Layer Shell masks,
reserved areas або фізичні кнопки в Hyprland. Не запускайте команди від root.

## Оновлення

```bash
cd ~/omarchy-sidebar
~/.local/bin/omarchy-sidebar stop
./install.sh --install-deps
~/.local/bin/omarchy-sidebar start
~/.local/bin/omarchy-sidebar status
~/.local/bin/omarchy-sidebar doctor
```

Відкрийте налаштування SUPER+ALT+F10. Чинні клавіші, сторінки, власні іконки,
repeatCommand, appearance/behavior і всі координати мають зберегтися. Старий JSON
без displayMode повинен використовувати сітку; збереження робить звичайний backup.

## Керування

- У сітці порівняйте стрілки/WASD та Enter/пробіл, зокрема на sparse grid.
- Для Chrome задайте у властивостях ярлика repeatCommand:
  `google-chrome-stable --new-window`. Звичайний клік активує наявне вікно;
  Shift+ЛКМ/Enter/пробіл виконують repeatCommand. Перевірте також зняття Shift
  після натискання, але до відпускання ЛКМ, та наступний звичайний клік.
- Обидві осі коліщатка й trackpad: сітка прокручується за своєю орієнтацією,
  каруселі змінюють вибір; Shift+коліщатко перемикає сторінку без scroll/selection.
- Не змінюйте глобальні прив’язки миші, якщо Hyprland сам перехоплює подію.
  У журналі є `launch input=mouse forceNew=… shiftAtPress=… clickModifiers=…`.
  Відсутність запису при кліку означає, що потрібна окрема перевірка доставки події.

## Лінійна карусель

- У «Зовнішньому вигляді» виберіть режим і збережіть. Для right/left/top/bottom перевірте
  центрування іконки та ряду, finite/loop, 0/16/128 відступів, 16/48/128 іконки,
  анімацію 0/180/2000 мс, фон on/off, full/grid/custom довжину.
- ЛКМ на іншій іконці вибирає/центрує, повторний ЛКМ запускає; Shift+ЛКМ запускає
  одразу. Перевірте Enter/пробіл, finite end та плавність wrap у loop.
- Порожні комірки видимі як проміжки, заголовки/лінії займають власні позиції;
  клавіатура та wheel пропускають декоративні/порожні позиції при виборі програми.

## Кругова карусель

- По черзі center/right/left/top/bottom: center має дугу300° з розривом знизу,
  крайові положення —180°. Текст не повертається; іконки мають optional rotation; вибрана іконка більша
  біля центра дуги, назва під нею. Клік по центральній іконці запускає її.
- Перевірте radius80/180/600 (обмежується доступним екраном), мінімальні/максимальні
  іконки/відступи, finite/loop, одну/дві/багато програм, цілком порожню сторінку.
- Перевірте малі монітори, scaling1/1.5/2, fullscreen guard, спільний hide delay,
  multi-monitor hotplug, системну панель на кожному краї. Карусель не резервує зону.
- Перевірте hover/error popup, сторінки, theme change та відсутність невидимого
  блокування інших вікон за межами відкритої поверхні.

## Налаштування та збереження

- Пройдіть усі7 пунктів лівого меню, прокручування форм, Icon Picker та файлові діалоги.
- У «Програми та комірки» збережено канонічний редактор; «Групи та перегородки»
  використовує той самий редактор і властивості. Перевірте add/move/delete/preview.
- Перемкніть усі режими й поверніться до сітки. Порівняйте порожні клітинки, pins,
  всі сторінки, координати, тексти/кольори/ID перегородок. Збережіть, перезапустіть,
  експортуйте/імпортуйте ZIP і перевірте ті самі дані.
- Повторіть SUPER+ALT+F10 після закриття/іншого workspace та перевстановлення без
  overrides. Перевірте systemd background, hidden idle та відсутність дублів.

```bash
~/.local/bin/omarchy-sidebar logs --follow
systemctl --user status omarchy-sidebar.service
```

## Коригування: input та декоративні фони

1. Відкрийте кожен режим наведенням і одразу перевірте WASD/Enter/Space/Esc.
   Відкрийте комбінацією й перевірте ЛКМ/Shift+ЛКМ/X/Y wheel. Фокус має бути у панелі
   незалежно від джерела, після close — повернутися звичайним вікнам. Перевірте
   pointer exit + hideDelay, клавішу під час pending hide, popup hover та інший монітор.
2. Circular disc/ring у5 положеннях: прозорі кути дійсно пропускають кліки на вікна,
   отвір кільця теж (крім hero/name/footer). Перевірте з активним compositor blur,
   reserved bar, DPI1/1.5/2, radius80/600. Border toggles/manual color мають працювати.
3. Перегородки line/lineText/text на обох межах груп рухаються радіально за wheel та
   keys, текст upright; icon rotation on/off незалежний від decoration spin.
4. Зовнішній вигляд → Декоративні фони: SVG/PNG з alpha для4 станів, original/accent,
   scale25/100/300%, opacity0/50/100%, offsets/rotation, spin-360/0/+360°/с.
   Переконайтеся, що оригінальна іконка збережена; перемкніть тему.
5. Per-item override on/off, окремий стан/наслідування/empty image; перевірте порядок
   center>selected>hovered>running, інші програми мають лишатися у global style.
6. Save/restart/ZIP/import/reinstall2×: перевірте assets у icons/, всі pages/pins,
   keys Z/F10, separators/coordinates. Hidden панель не повинна крутити декорації.

## Доопрацьований Appearance / rows / presets

- Перевірте один selector3 modes й відсутність окремого пункту «Каруселі». Grid-only,
  linear-only та circular-only поля не повинні показуватися в інших режимах. Спільні
  кольори/рамка/decorations мають зберігатися, незалежні sizes/spacing/loop — теж.
- У popup декорацій по черзі задайте всі4 стани через tabs, а не лише hover; original/
  accent on/off, прямокутні SVG/PNG, scale/offset/rotation. Нульовий offset має однакові
  центри іконки й фону. Перевірте theme change та per-item overrides.
- WASD/стрілки/Shift Space після hover open, toggle open, mouse selection і page switch;
  повторіть на українській/англійській розкладці. Enter не повинен дублювати launch.
- Linear row на vertical/horizontal: within row, across row, sparse rows та wheel;
  вибір не має губитися при центруванні/finite/loop.
- Circular rows1/2/3/6, radius80/260/600, scale1/1.5/2: synchronous angular blocks,
  holes/padding/groups, звичайні separators на всій товщині поясу, fixed boundaries
  нерухомі. Малий радіус може зменшити effective rows; програми не зникають із JSON.
- Edge center для left/right/top/bottom точно на доступному краї; central X/Y рухає
  тільки hero. Перевірте системну панель/reserved area та pass-through маску після shift.
- Create/save/load/rename/delete шаблонів, duplicate names, повторне відкриття settings,
  save/restart/ZIP roundtrip/reinstall2×. Порівняйте pages/items/coords/keys до й після.

## Прямокутні блоки — 2026-12-20

1. Circular rows2/3/6 × canonical columns2/3/4: заповніть частину клітинок, лишіть
   holes, internal line/text та boundary separator. Перевірте rigid rectangle на
   кількох кутах, неповний останній блок, wheel/WASD/Page switch, finite/loop.
2. Icon rotation on/off: centers cells не змінюються; artwork або лишається upright,
   або обертається разом із блоком. Внутрішні лінії/заголовки рухаються тим самим transform.
3. Shared icon48/64, cell0/80, spacing0/12/48, block gap0/48/128: grid/editor/linear/
   circle повинні використовувати однакові значення. Перевірте Glow/Shift+click/launch.
4. Outer800/1000, inner0/200/400, auto0/-1, radial0/25/50/100%, angular-90/0/+90°;
   статичні межі дуги не рухаються. Всі5 positions, reserved system bar, scale/hotplug.
   Незалежна геометрія може навмисно вивести блок за фон або viewport — config не обрізається.
5. Templates create/save/load, restart, ZIP/import, reinstall2×: звірте geometry/pins/
   source coordinates/separators/Z/F10. Перевірте маску блоків поза кільцем у Hyprland.
