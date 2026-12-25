pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "Pages.js" as Pages

FloatingWindow {
    id: window
    required property var controller
    property var draft: null
    property string editPageId: "main"
    property string themeKey: ""
    property string baseline: ""
    readonly property bool dirty: revision>=0 && !!draft && JSON.stringify(draft)!==baseline
    readonly property var draftPage: revision>=0 && draft ? (draft.pages.find(p=>p.id===editPageId)||draft.pages[0]) : null
    property int cell: 0
    property var dragged: null
    property int draggedIndex: -1
    property int revision: 0
    property string selectedSeparatorId: ""
    property bool placing: false
    property string movingSeparatorId: ""
    property color separatorForeground: controller.accent
    property string iconRoot: ""
    property var iconTarget: null
    property alias iconPicker: picker
    readonly property var separators: revision >= 0 && draftPage ? (draftPage.separators || []).slice() : []
    readonly property var editingEntry: selectedSeparatorId ? separatorById(selectedSeparatorId) : tabs.currentIndex===2 ? null : itemAt(cell, revision)
    readonly property bool saving: controller.saveStatus === "Збереження…"
    function acceptSaved(config) {
        draft = normalizedDraft(config);
        if(!draft.pages.some(p=>p.id===editPageId)) editPageId=draft.pages[0].id;
        baseline=JSON.stringify(draft);
        if (!separatorById(selectedSeparatorId)) selectedSeparatorId = "";
        revision++;
    }
    visible: false
    title: I18n.tr("Omarchy Sidebar — Налаштування")
    implicitWidth: Math.min(980, screen ? screen.width - 40 : 980)
    implicitHeight: Math.min(760, screen ? screen.height - 40 : 760)
    color: window.controller.background
    function showSettings() {
        console.info("settings show requested visible=" + visible);
        if (!window.controller.config) {
            console.warn("settings show rejected: configuration not loaded");
            return {visible: false, reason: "configuration not loaded"};
        }
        window.controller.close();
        if (picker.visible) picker.visible = false;
        const reused = visible;
        if(visible && !backingWindowVisible && !minimized) {console.info("settings remapping hidden backing window");visible=false;}
        if (!reused) {
            window.controller.saveStatus = "";
            cell = 0;
            selectedSeparatorId = "";
            dragged = null;
            draggedIndex = -1;
            draft = normalizedDraft(window.controller.config);
            I18n.language=draft.behavior.language||"auto";
            editPageId=draft.pages.some(p=>p.id===window.controller.activePageId) ? window.controller.activePageId : draft.pages[0].id;
            baseline=JSON.stringify(draft);
            cancelPlacement(); leftTabs.currentIndex = 0;
        }
        minimized = false;
        visible = true;
        console.info("settings show result visible=" + visible + " reused=" + reused);
        return {visible: visible, reused: reused};
    }
    onVisibleChanged: { if(!visible) I18n.language=(controller.behavior||controller.config.behavior||{}).language||"auto"; console.info("settings visibility=" + visible); if (!visible) { cancelPlacement(); propertyEditor.closeDialogs(); globalDecorations.closeDialogs(); picker.visible = false; } }
    onClosed:{console.info("settings native close: hiding reusable window");visible=false;minimized=false;}
    onBackingWindowVisibleChanged: console.info("settings mapped=" + backingWindowVisible)
    function itemAt(index, currentRevision) {
        if (!draftPage || index < 0 || index >= draft.appearance.columns * draft.appearance.rows) return null;
        return draftPage.items.find(i => i.row === Math.floor(index / draft.appearance.columns) && i.column === index % draft.appearance.columns) || null;
    }
    function put(index, item, sourceIndex) {
        if (!draft || !item || index < 0 || index >= draft.appearance.columns * draft.appearance.rows) return;
        var items = draftPage.items;
        var target = itemAt(index);
        var source = sourceIndex >= 0 ? itemAt(sourceIndex) : null;
        if (source === target && source) return;
        if (source) {
            let oldRow = source.row, oldColumn = source.column;
            source.row = Math.floor(index / draft.appearance.columns); source.column = index % draft.appearance.columns;
            if (target) { target.row = oldRow; target.column = oldColumn; }
        } else {
            if (target) items.splice(items.indexOf(target), 1);
            let added = JSON.parse(JSON.stringify(item));
            added.row = Math.floor(index / draft.appearance.columns); added.column = index % draft.appearance.columns;
            items.push(added);
        }
        revision++;
        selectCell(index);
    }
    function remove(index) {
        var item = itemAt(index);
        if (item) draftPage.items.splice(draftPage.items.indexOf(item), 1);
        revision++;
    }
    function addFolder(openDialog) {
        cancelPlacement();
        if (cell < 0) cell = 0;
        if (itemAt(cell)) {
            let empty = -1;
            for (let i = 0; i < draft.appearance.columns * draft.appearance.rows; ++i) {
                if (!itemAt(i)) { empty = i; break; }
            }
            if (empty < 0) { controller.error = "Немає вільної клітинки для папки. Збільште сітку або звільніть клітинку."; return; }
            cell = empty;
        }
        selectedSeparatorId = "";
        put(cell, {kind:"folder", name:I18n.tr("Папка"), path:Quickshell.env("HOME"), icon:"folder"}, -1);
        if (openDialog !== false) propertyEditor.chooseFolder();
    }
    function selectDraftPage(id) {
        if(!draft || !draft.pages.some(p=>p.id===id)) return;
        cancelPlacement();editPageId=id;cell=0;selectedSeparatorId="";dragged=null;draggedIndex=-1;iconTarget=null;picker.visible=false;revision++;
    }
    function nextDraftPage(delta) {
        if(!draft || draft.pages.length<2) return;
        const index=draft.pages.findIndex(p=>p.id===editPageId);
        selectDraftPage(draft.pages[(index+delta+draft.pages.length)%draft.pages.length].id);
    }
    function transferSelected(targetId,copy) {
        try {
            if(Pages.transfer(draft,editPageId,targetId,editingEntry,copy)) {cancelPlacement();selectedSeparatorId="";cell=-1;revision++;}
        } catch(error) {controller.error=String(error);}
    }
    function previewColor(role){
        const a=revision>=0 && draft?draft.appearance:({});
        return a.autoTheme?(controller.theme && controller.theme[role]||controller[role]):a[role]||controller[role];
    }
    function normalizedDraft(config) {
        const copy = JSON.parse(JSON.stringify(config));
        for(const page of copy.pages) {
            const seen = new Set();
            for (const entry of (page.separators || [])) {
                if (!entry.id || seen.has(entry.id)) entry.id = newSeparatorId();
                seen.add(entry.id);
                if (entry.autoColor === undefined) entry.autoColor = !entry.color;
            }
        }
        return copy;
    }
    function newSeparatorId() { return "sep-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2) + Math.random().toString(36).slice(2); }
    function separatorById(id) { return revision >= 0 && draftPage ? (draftPage.separators || []).find(entry => entry.id === id) || null : null; }
    function selectCell(index) { tabs.currentIndex=1; cell = index; selectedSeparatorId = ""; leftTabs.currentIndex = 1; }
    function selectSeparator(id) { if (separatorById(id)) { tabs.currentIndex=2; selectedSeparatorId = id; leftTabs.currentIndex = 1; } }
    function addSeparator() {
        if (placing) { cancelPlacement(); return; }
        if (!draft || draft.appearance.rows < 2) { controller.error = "Для розміщення перегородки потрібно щонайменше два ряди."; return; }
        movingSeparatorId = ""; placing = true;
    }
    function beginMove(id) {
        if (draft.appearance.rows < 2) { controller.error = "Для переміщення перегородки потрібно щонайменше два ряди."; return; }
        if (separatorById(id)) { selectSeparator(id); movingSeparatorId = id; placing = true; }
    }
    function cancelPlacement() { placing = false; movingSeparatorId = ""; }
    function previewSeparator(position) {
        const existing = separatorById(movingSeparatorId);
        const entry = existing ? JSON.parse(JSON.stringify(existing)) : {kind:"separator", length:70, thickness:1, opacity:0.4, autoColor:true, color:"", offset:0};
        entry.position = position;
        return entry;
    }
    function confirmPlacement(position) {
        if (!placing || !draft || position < 1 || position >= draft.appearance.rows || Math.floor(position) !== position) return;
        const existing = separatorById(movingSeparatorId);
        let id;
        if (existing) { existing.position = position; id = existing.id; }
        else {
            if (movingSeparatorId) { cancelPlacement(); return; }
            if (separators.length >= 200) { controller.error = "Максимум 200 перегородок."; cancelPlacement(); return; }
            const entry = previewSeparator(position);
            entry.id = newSeparatorId(); id = entry.id;
            draftPage.separators = (draftPage.separators || []).concat([entry]);
        }
        revision++;
        cancelPlacement(); selectSeparator(id);
    }
    function removeSeparator(id) {
        if (!separatorById(id)) return;
        draftPage.separators = draftPage.separators.filter(entry => entry.id !== id);
        if (movingSeparatorId === id) cancelPlacement();
        if (selectedSeparatorId === id) { selectedSeparatorId = ""; cell = -1; }
        revision++;
    }
    function removeSelected() { if (selectedSeparatorId) removeSeparator(selectedSeparatorId); else remove(cell); }
    IconPicker {
        id: picker
        cacheKey: window.themeKey
        parentWindow: window
        foreground: window.controller.foreground; background: window.controller.background; accent: window.controller.accent
        onChosen: value => {
            if (window.iconTarget) { if (value) window.iconTarget.customIcon = value; else delete window.iconTarget.customIcon; window.revision++; }
        }
        onVisibleChanged: { if (!visible) window.iconTarget = null; }
    }
    ThemeSurface {
        id:surface;objectName:"settingsSurface"
        anchors.fill:parent;padding:16
        backgroundColor:window.controller.background
        foreground:window.controller.foreground
        accent:window.controller.accent
        contentItem:ColumnLayout {
        objectName:"settingsLayout"
        RowLayout {
            Layout.fillWidth:true;Layout.fillHeight:true;spacing:12
            ListView {
                id:tabs;objectName:"mainTabs";Layout.preferredWidth:Math.min(190,Math.max(120,window.width*0.2));Layout.fillHeight:true
                clip:true;currentIndex:1;spacing:4
                model:[I18n.tr("Загальні"),I18n.tr("Програми та комірки"),I18n.tr("Групи та перегородки"),I18n.tr("Зовнішній вигляд"),I18n.tr("Керування та гарячі клавіші"),I18n.tr("Імпорт та експорт"),I18n.tr("Діагностика")]
                delegate:ItemDelegate {
                    id:navDelegate
                    required property int index
                    required property string modelData
                    width:ListView.view.width;text:modelData;highlighted:tabs.currentIndex===index
                    contentItem:Label{text:navDelegate.text;wrapMode:Text.WordWrap;color:window.controller.foreground}
                    onClicked:{tabs.currentIndex=index;if(index===2){leftTabs.currentIndex=1;}window.cancelPlacement();}
                }
            }
            StackLayout {
                enabled:!window.saving && !picker.visible
                currentIndex:[4,0,0,1,2,3,3][tabs.currentIndex]
                Layout.fillWidth:true;Layout.fillHeight:true
            SplitView {
                orientation: Qt.Horizontal
                ColumnLayout {
                    SplitView.preferredWidth: Math.min(360,Math.max(260,window.width*0.35)); SplitView.minimumWidth: Math.min(260,window.width*0.3)
                    TabBar {
                        id: leftTabs; Layout.fillWidth: true;visible:tabs.currentIndex===1
                        TabButton { text: I18n.tr("Програми") }
                        TabButton { text: I18n.tr("Властивості") }
                    }
                    StackLayout {
                        currentIndex: tabs.currentIndex===2?1:leftTabs.currentIndex; Layout.fillWidth: true; Layout.fillHeight: true
                        ColumnLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            TextField { id: search; Layout.fillWidth: true; placeholderText: I18n.tr("Пошук програм…") }
                            ListView {
                                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                                model: DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(search.text.toLowerCase())).sort((a,b) => a.name.localeCompare(b.name))
                                delegate: Rectangle {
                                    id: appRow
                                    required property var modelData
                                    width: ListView.view.width; height: 48
                                    color: rowMouse.containsMouse ? window.controller.accent : "transparent"
                                    property var payload: ({kind: "desktop", desktopId: modelData.id, name: modelData.name, icon: modelData.icon})
                                    Row { spacing: 10; anchors.verticalCenter: parent.verticalCenter
                                        Image { width: 32; height: 32; source: Quickshell.iconPath(appRow.modelData.icon, "application-x-executable") }
                                        Label { width: 260; text: appRow.modelData.name; elide: Text.ElideRight; color: window.controller.foreground }
                                    }
                                    MouseArea {
                                        id: rowMouse; anchors.fill: parent; hoverEnabled: true
                                        drag.target: ghost
                                        onPressed: { window.dragged = appRow.payload; window.draggedIndex = -1; }
                                        onReleased: { ghost.Drag.drop(); ghost.x = 0; ghost.y = 0; window.dragged = null; window.draggedIndex = -1; }
                                        onCanceled: { ghost.Drag.cancel(); ghost.x = 0; ghost.y = 0; window.dragged = null; }
                                        onDoubleClicked: window.put(window.cell, appRow.payload, -1)
                                    }
                                    Item { id: ghost; width: 32; height: 32; Drag.active: rowMouse.drag.active; Drag.hotSpot.x: 16; Drag.hotSpot.y: 16; Drag.keys: ["sidebar-item"] }
                                }
                            }
                            Label { text: I18n.tr("Власна команда / скрипт"); color: window.controller.foreground }
                            TextField { id: customName; placeholderText: I18n.tr("Назва"); Layout.fillWidth: true }
                            TextField { id: customCommand; placeholderText: I18n.tr("Команда sh або шлях до скрипту"); Layout.fillWidth: true }
                            TextField { id: customIcon; placeholderText: I18n.tr("Назва системної іконки (необов’язково)"); Layout.fillWidth: true }
                            Button {
                                text: I18n.tr("Додати у вибрану клітинку"); enabled: customName.text.trim() !== "" && customCommand.text.trim() !== ""
                                onClicked: window.put(window.cell, {kind: "command", name: customName.text, command: customCommand.text, icon: customIcon.text || "application-x-executable"}, -1)
                            }
                        }
                        ScrollView {
                            id: propertiesScroll;objectName:"propertiesScroll"; clip: true
                            ColumnLayout {
                                width: propertiesScroll.availableWidth
                                ComboBox {
                                    Layout.fillWidth: true
                                    textRole: "label"; valueRole: "id"
                                    model: (tabs.currentIndex===2?[]:[{id:"", label:I18n.tr("Іконка у клітинці")}]).concat(window.separators.map((entry,index) => ({id:entry.id,label:I18n.tr("Перегородка ") + (index+1)})))
                                    currentIndex: Math.max(0, window.separators.findIndex(entry => entry.id === window.selectedSeparatorId) + (tabs.currentIndex===2?0:1))
                                    onActivated: { if (currentValue) window.selectSeparator(currentValue); else window.selectCell(window.cell); }
                                }
                                Label { visible: !window.editingEntry; text: I18n.tr("Виберіть ярлик або перегородку у сітці."); wrapMode: Text.WordWrap; Layout.fillWidth: true; color: window.controller.foreground }
                                ItemEditor {
                                    id: propertyEditor; objectName: "itemEditor"
                                    visible: !!window.editingEntry && (tabs.currentIndex!==2 || !!window.selectedSeparatorId); Layout.fillWidth: true;Layout.minimumWidth:0;Layout.maximumWidth:propertiesScroll.availableWidth
                                    entry: window.editingEntry; backgroundColor:window.previewColor("background");globalDecorations:window.revision>=0 && window.draft?window.draft.appearance.decorations||({}):({}); foreground: window.previewColor("foreground"); accent: window.previewColor("accent")
                                    separatorForeground: window.separatorForeground
                                    iconRoot: window.iconRoot; revision: window.revision
                                    onChanged: window.revision++
                                    onPickIconRequested: { window.iconTarget = window.editingEntry; picker.openFor(window.iconTarget); }
                                }
                                GroupSettings {editor:window;visible:tabs.currentIndex===2;Layout.fillWidth:true}
                                Button { visible: !!window.selectedSeparatorId; text: I18n.tr("Перемістити між рядами"); onClicked: window.beginMove(window.selectedSeparatorId) }
                                Button { text: I18n.tr("Видалити"); enabled: !!window.editingEntry; onClicked: window.removeSelected() }
                                ComboBox {
                                    id:targetPage;visible:!!window.draft && window.draft.pages.length>1;Layout.fillWidth:true
                                    textRole:"name";valueRole:"id"
                                    model:window.revision>=0 && window.draft ? window.draft.pages.filter(p=>p.id!==window.editPageId).map(p=>({id:p.id,name:Pages.name(p,I18n.tr("Головна"))})) : []
                                }
                                RowLayout {
                                    visible:targetPage.visible
                                    Button {text:I18n.tr("Копіювати →");enabled:!!window.editingEntry;onClicked:window.transferSelected(targetPage.currentValue,true)}
                                    Button {text:I18n.tr("Перемістити →");enabled:!!window.editingEntry;onClicked:window.transferSelected(targetPage.currentValue,false)}
                                }
                            }
                        }
                    }
                }
                ColumnLayout {
                    SplitView.fillWidth: true; SplitView.minimumWidth: Math.min(180,window.width*0.22)
                    ComboBox {
                        Layout.fillWidth:true;textRole:"name";valueRole:"id"
                        model:window.revision>=0 && window.draft?window.draft.pages.map(p=>({id:p.id,name:Pages.name(p,I18n.tr("Головна"))})):[]
                        currentIndex:window.draft?Math.max(0,window.draft.pages.findIndex(p=>p.id===window.editPageId)):0
                        onActivated:window.selectDraftPage(currentValue)
                    }
                    RowLayout {
                        Button { visible:tabs.currentIndex===1;text: I18n.tr("+ Папка"); onClicked: window.addFolder() }
                        Button { visible:tabs.currentIndex===2;objectName: "separatorPlacementButton"; text: window.placing ? I18n.tr("Скасувати (Esc)") : I18n.tr("+ Перегородка"); onClicked: window.addSeparator() }
                    }
                    Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: window.controller.foreground; text: window.placing ? I18n.tr("Оберіть проміжок між рядами. ЛКМ — підтвердити; Esc — скасувати.") : I18n.tr("Перетягніть програму. Перегородка: ЛКМ — властивості, ПКМ — меню.") }
                    GridEditor { id: gridCanvas; objectName: "gridEditor"; Layout.fillWidth: true; Layout.fillHeight: true; editor: window }
                }
            }
            ScrollView {
                id:appearanceScroll;objectName:"appearanceScroll";clip:true;contentWidth:availableWidth
                ColumnLayout {
                    width:appearanceScroll.availableWidth
                    StylePresetEditor {objectName:"stylePresetEditor";Layout.fillWidth:true;editor:window}
                    SharedGeometrySettings {Layout.fillWidth:true;editor:window}
                    ToolSeparator {orientation:Qt.Horizontal;Layout.fillWidth:true}
                    Label {text: I18n.tr("Розташування та довжина"); color: window.controller.foreground }
                    Repeater {
                        model: [{key:"side",label:I18n.tr("Сторона"),values:["right","left","top","bottom"],labels:[I18n.tr("Праворуч"),I18n.tr("Ліворуч"),I18n.tr("Зверху"),I18n.tr("Знизу")]},
                                {key:"lengthMode",label:I18n.tr("Довжина"),values:["full","grid","custom"],labels:[I18n.tr("На весь край"),I18n.tr("За сіткою"),I18n.tr("Власна")]},
                                {key:"alignment",label:I18n.tr("Вирівнювання"),values:["start","center","end"],labels:[I18n.tr("На початку"),I18n.tr("По центру"),I18n.tr("У кінці")]}]
                        delegate: RowLayout {
                            id: option
                            required property var modelData
                            Label { text: option.modelData.label; color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(210,window.width*0.3) }
                            ComboBox {
                                model: option.modelData.labels
                                currentIndex: window.revision >= 0 && window.draft ? Math.max(0,option.modelData.values.indexOf(window.draft.appearance[option.modelData.key])) : 0
                                onActivated: { window.draft.appearance[option.modelData.key]=option.modelData.values[currentIndex]; window.revision++; window.cancelPlacement(); }
                            }
                        }
                    }
                    Repeater {
                        model: [{key:"lengthPercent",label:I18n.tr("Власна довжина, %"),min:1,max:100,scale:1,defaultValue:70},
                                {key:"borderWidth",label:I18n.tr("Зовнішня рамка, px"),min:0,max:8,scale:1,defaultValue:1}]
                        delegate: RowLayout {
                            id: setting
                            visible:modelData.key!=="lengthPercent" || (!!window.draft && window.draft.appearance.lengthMode==="custom")
                            required property var modelData
                            Label { text: setting.modelData.label; color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(260,window.width*0.3) }
                            WheelSpinBox { from: setting.modelData.min; to: setting.modelData.max; editable: true; value: window.revision >= 0 && window.draft ? Math.round((window.draft.appearance[setting.modelData.key] === undefined ? setting.modelData.defaultValue : window.draft.appearance[setting.modelData.key])*setting.modelData.scale) : 0; onValueModified: { window.draft.appearance[setting.modelData.key]=value/setting.modelData.scale; window.revision++; } }
                        }
                    }
                    MiniGridPreview {  Layout.fillWidth: true; Layout.preferredHeight: 140; config: window.draft; page: window.draftPage; revision: window.revision; foreground: window.previewColor("foreground"); accent: window.previewColor("accent") }
                    ToolSeparator {orientation:Qt.Horizontal;Layout.fillWidth:true}
                    Label {text:I18n.tr("Спільна рамка та декоративні фони");font.bold:true;color:window.controller.foreground}
                    CheckBox {text:I18n.tr("Показувати зовнішню рамку");checked:window.revision>=0 && window.draft ? window.draft.appearance.borderVisible!==false : true;onToggled:{window.draft.appearance.borderVisible=checked;window.revision++;}}
                    TextField {Layout.fillWidth:true;placeholderText:I18n.tr("Колір рамки #rrggbb; порожній = foreground");text:window.draft ? window.draft.appearance.borderColor||"" : "";onTextEdited:{window.draft.appearance.borderColor=text;window.revision++;}}
                    DecorationEditor {
                        id:globalDecorations;objectName:"globalDecorationEditor";Layout.fillWidth:true
                        target:window.draft?window.draft.appearance:null;revision:window.revision
                        foreground:window.previewColor("foreground");backgroundColor:window.previewColor("background");accent:window.previewColor("accent");iconRoot:window.iconRoot
                        onChanged:window.revision++
                    }
                    RunningSettings { Layout.fillWidth:true;editor:window }
                    Label {text:I18n.tr("Геометрія сітки"); color: window.controller.foreground }
                    Repeater {
                        model: [{key:"radius",label:I18n.tr("Заокруглення"),min:0,max:64}]
                        delegate: RowLayout {
                            id: formRow1
                            required property var modelData
                            Label { text: formRow1.modelData.label; color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(210,window.width*0.3) }
                            WheelSpinBox { from: formRow1.modelData.min; to: formRow1.modelData.max; editable: true; value: window.draft ? window.draft.appearance[formRow1.modelData.key] : from; onValueModified: { window.draft.appearance[formRow1.modelData.key] = value; if (formRow1.modelData.key === "radius") window.draft.appearance.followBarStyle = false; window.cell = Math.min(window.cell, window.draft.appearance.columns * window.draft.appearance.rows - 1); window.revision++; } }
                        }
                    }
                    ToolSeparator {orientation:Qt.Horizontal;Layout.fillWidth:true}
                    Label {text:I18n.tr("Спільна палітра та прозорість");font.bold:true;color:window.controller.foreground}
                    CheckBox {
                        text: I18n.tr("Наслідувати геометрію системної панелі (alpha, заокруглення)")
                        checked: window.revision >= 0 && window.draft ? !!window.draft.appearance.followBarStyle : true
                        onToggled: { window.draft.appearance.followBarStyle = checked; window.revision++; }
                    }
                    RowLayout {
                        Label { text: I18n.tr("Непрозорість"); color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(210,window.width*0.3) }
                        WheelSlider { from: 0.1; to: 1; value: window.draft ? window.draft.appearance.opacity : 0.95; onMoved: { window.draft.appearance.opacity = value; window.draft.appearance.followBarStyle = false; window.revision++; } }
                    }
                    CheckBox { text: I18n.tr("Кольори активної теми Omarchy"); checked: window.draft ? window.draft.appearance.autoTheme : true; onToggled: {window.draft.appearance.autoTheme=checked;window.revision++;} }
                    Repeater {
                        model: [{key:"background",label:I18n.tr("Тло")},{key:"foreground",label:I18n.tr("Текст")},{key:"accent",label:I18n.tr("Акцент")}]
                        delegate: RowLayout {
                            id: formRow2
                            required property var modelData
                            Label { text: formRow2.modelData.label; color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(210,window.width*0.3) }
                            TextField { text: window.draft ? window.draft.appearance[formRow2.modelData.key] : ""; placeholderText: "#rrggbb"; onTextEdited: {window.draft.appearance[formRow2.modelData.key] = text;window.revision++;} }
                        }
                    }
                }
            }
            ScrollView {
                id:behaviorScroll;clip:true;contentWidth:availableWidth
                ColumnLayout {
                    width:behaviorScroll.availableWidth
                    Repeater {
                        model: [{key:"toggleKey",label:I18n.tr("Відкрити / закрити")},{key:"settingsKey",label:I18n.tr("Налаштування")}]
                        delegate: RowLayout {
                            id: formRow3
                            required property var modelData
                            Layout.fillWidth: true
                            Label { text: formRow3.modelData.label; color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(250,window.width*0.3) }
                            TextField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 480
                                text: window.draft ? window.draft.behavior[formRow3.modelData.key] : ""
                                onTextEdited: {window.draft.behavior[formRow3.modelData.key] = text;window.revision++;}
                            }
                        }
                    }
                    Label { text: I18n.tr("Формат: SUPER + SHIFT + Z. Конфліктні комбінації відхиляються."); color: window.controller.foreground }
                    Repeater {
                        model: [{key:"edgeWidth",label:I18n.tr("Ширина зони, px"),min:1,max:24},{key:"edgeStart",label:I18n.tr("Початок зони, % краю"),min:0,max:99},{key:"edgeEnd",label:I18n.tr("Кінець зони, % краю"),min:1,max:100},{key:"openDelay",label:I18n.tr("Затримка відкриття, мс"),min:0,max:3000},{key:"hideDelay",label:I18n.tr("Затримка приховування, мс"),min:0,max:3000},{key:"animationDuration",label:I18n.tr("Анімація, мс"),min:0,max:2000}]
                        delegate: RowLayout {
                            id: formRow4
                            required property var modelData
                            Label { text: formRow4.modelData.label; color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(250,window.width*0.3) }
                            WheelSpinBox { from: formRow4.modelData.min; to: formRow4.modelData.max; editable: true; value: window.draft ? window.draft.behavior[formRow4.modelData.key] : from; onValueModified: {window.draft.behavior[formRow4.modelData.key] = value;window.revision++;} }
                        }
                    }
                    CheckBox { text: I18n.tr("Зона активації відповідає компактній панелі"); checked: window.draft ? window.draft.behavior.activationFollowsPanel !== false : true; onToggled: {window.draft.behavior.activationFollowsPanel=checked;window.revision++;} }
                }
            }
            Diagnostics { objectName:"diagnosticsPanel"; controller:window.controller;archiveOnly:tabs.currentIndex===5;active:window.visible && tabs.currentIndex===6;dirty:window.dirty }
            ScrollView {
                id:generalScroll;clip:true;contentWidth:availableWidth
                ColumnLayout {
                    width:generalScroll.availableWidth
                    Label {text:I18n.tr("Загальні");font.bold:true;color:window.controller.foreground}
                    RowLayout {
                        Label { text:I18n.tr("Мова"); color:window.controller.foreground }
                        ComboBox { objectName:"languageSelector"; model:[I18n.tr("Автоматично"),"English","Українська"]; currentIndex:window.draft ? Math.max(0,["auto","en","uk"].indexOf(window.draft.behavior.language||"auto")):0; onActivated:{window.draft.behavior.language=["auto","en","uk"][currentIndex]; I18n.language=window.draft.behavior.language;window.revision++;} }
                    }
                    PageManager {Layout.fillWidth:true;editor:window;enabled:!!window.draft && !window.saving}
                    RowLayout {
                        Label { text: I18n.tr("Помилки"); color: window.controller.foreground; wrapMode:Text.WordWrap; Layout.preferredWidth: Math.min(250,window.width*0.3) }
                        ComboBox { model: [I18n.tr("Компактний індикатор"),I18n.tr("Повне повідомлення"),I18n.tr("Тільки журнал")]; currentIndex: window.draft ? Math.max(0,["indicator","full","log"].indexOf(window.draft.behavior.errorMode)) : 0; onActivated: {window.draft.behavior.errorMode=["indicator","full","log"][currentIndex];window.revision++;} }
                    }
                    RowLayout {
                        Label {text:I18n.tr("Відкриті програми");color:window.controller.foreground;wrapMode:Text.WordWrap; Layout.preferredWidth:Math.min(250,window.width*0.3)}
                        ComboBox {Layout.fillWidth:true;model:[I18n.tr("Завжди запускати"),I18n.tr("Активувати вікно"),I18n.tr("Активувати; Shift — повторний запуск")];currentIndex:window.draft ? Math.max(0,["always","focus","focus-shift"].indexOf(window.draft.behavior.launchMode||"focus-shift")) : 2;onActivated:{window.draft.behavior.launchMode=["always","focus","focus-shift"][currentIndex];window.revision++;}}
                    }
                    CheckBox { text: I18n.tr("Автозапуск"); checked: window.draft ? window.draft.behavior.autostart : true; onToggled: {window.draft.behavior.autostart=checked;window.revision++;} }
                    CheckBox { text: I18n.tr("Блокувати у повноекранному режимі"); checked: window.draft ? window.draft.behavior.blockFullscreen : true; onToggled: {window.draft.behavior.blockFullscreen=checked;window.revision++;} }
                }
            }
            }

        }
        Label { text: I18n.message(window.controller.error || window.controller.saveStatus); visible: text !== ""; color: window.controller.error ? "#ff7777" : window.controller.foreground; textFormat:Text.PlainText;maximumLineCount:2;elide:Text.ElideRight;wrapMode: Text.WordWrap; Layout.fillWidth: true }
        RowLayout {
            Item { Layout.fillWidth: true }
            Button { text: I18n.tr("Закрити"); onClicked: window.visible = false }
            Button { text: I18n.tr("Зберегти"); enabled: !!window.draft && !window.saving && !window.placing && !picker.visible; onClicked: window.controller.save(window.draft) }
        }
    }
    }
}
