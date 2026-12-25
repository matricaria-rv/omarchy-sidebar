pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    property string language: "auto"
    readonly property string effectiveLanguage: language === "auto" ? (/^uk([_.@-]|$)/i.test(Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG")) ? "uk" : "en") : language
    property var english: ({})
    property var ukrainian: ({})
    property FileView englishFile: FileView {
        path: Quickshell.shellPath("locales/en.json")
        onLoaded: root.english = JSON.parse(text())
        onLoadFailed: console.error("Unable to load English translations")
    }
    property FileView ukrainianFile: FileView {
        path: Quickshell.shellPath("locales/uk.json")
        onLoaded: root.ukrainian = JSON.parse(text())
        onLoadFailed: console.error("Unable to load Ukrainian translations")
    }
    function tr(source) {
        const catalog = effectiveLanguage === "uk" ? ukrainian : english;
        return catalog[source] === undefined ? source : catalog[source];
    }
    // Translate at display time: stored errors and user data remain untouched.
    function message(value) {
        const text = String(value || "");
        if (text in english) return tr(text);
        if(text.startsWith("Error: ")) return message(text.slice(7));
        const keys=Object.keys(english).sort((a,b)=>b.replace(/\{\d+\}/g,"").length-a.replace(/\{\d+\}/g,"").length);
        for(const source of keys) {
            if(!/\{\d+\}/.test(source)) continue;
            const escaped=source.replace(/[.*+?^${}()|[\]\\]/g,"\\$&");
            const indices=[];
            const pattern=escaped.replace(/\\\{(\d+)\\\}/g,(_,index)=>{indices.push(Number(index));return "([\\s\\S]*?)";});
            const match=new RegExp("^"+pattern+"$").exec(text);
            if(match){const values={};indices.forEach((index,i)=>values[index]=match[i+1]);return tr(source).replace(/\{(\d+)\}/g,(_,index)=>values[index]);}
        }
        return text;
    }
}
