// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct HaloStrings {
    /// A name, kept the same in every language.
    let title = "Halo"
    let toggle: String
    let caption: String
    let pages: String
    let pagesHint: String
    let release: String
    let click: String
}

extension FeatureStrings {
    static func halo(_ language: AppLanguage) -> HaloStrings {
        switch language {
        case .enUS: return HaloStrings(toggle: "Halo ring",
            caption: "Hold the shortcut, point at a page and let go to open it. Tap the shortcut to keep the ring open and click a page.",
            pages: "Pages on the ring", pagesHint: "Choose up to eight.",
            release: "Let go to open", click: "Click to open")
        case .nl: return HaloStrings(toggle: "Halo-ring",
            caption: "Houd de sneltoets ingedrukt, wijs een pagina aan en laat los om die te openen. Tik op de sneltoets om de ring open te houden en klik op een pagina.",
            pages: "Pagina’s op de ring", pagesHint: "Kies er maximaal acht.",
            release: "Laat los om te openen", click: "Klik om te openen")
        case .ptBR: return HaloStrings(toggle: "Anel Halo",
            caption: "Segure o atalho, aponte para uma página e solte para abri-la. Toque no atalho para manter o anel aberto e clique em uma página.",
            pages: "Páginas no anel", pagesHint: "Escolha até oito.",
            release: "Solte para abrir", click: "Clique para abrir")
        case .tr: return HaloStrings(toggle: "Halo halkası",
            caption: "Kısayolu basılı tutun, bir sayfaya yönelin ve açmak için bırakın. Halkayı açık tutmak için kısayola dokunun ve bir sayfaya tıklayın.",
            pages: "Halkadaki sayfalar", pagesHint: "En fazla sekiz tane seçin.",
            release: "Açmak için bırakın", click: "Açmak için tıklayın")
        case .ru: return HaloStrings(toggle: "Кольцо Halo",
            caption: "Удерживайте сочетание клавиш, наведите на страницу и отпустите, чтобы открыть её. Нажмите сочетание коротко, чтобы кольцо осталось открытым, и щёлкните страницу.",
            pages: "Страницы на кольце", pagesHint: "Выберите до восьми.",
            release: "Отпустите, чтобы открыть", click: "Щёлкните, чтобы открыть")
        case .es: return HaloStrings(toggle: "Anillo Halo",
            caption: "Mantén pulsado el atajo, apunta a una página y suelta para abrirla. Pulsa el atajo para dejar el anillo abierto y haz clic en una página.",
            pages: "Páginas del anillo", pagesHint: "Elige hasta ocho.",
            release: "Suelta para abrir", click: "Haz clic para abrir")
        case .ca: return HaloStrings(toggle: "Anell Halo",
            caption: "Mantén premuda la drecera, apunta a una pàgina i deixa anar per obrir-la. Prem la drecera per deixar l’anell obert i fes clic en una pàgina.",
            pages: "Pàgines de l’anell", pagesHint: "Tria’n fins a vuit.",
            release: "Deixa anar per obrir", click: "Fes clic per obrir")
        case .sk: return HaloStrings(toggle: "Prstenec Halo",
            caption: "Podržte skratku, ukážte na stránku a pustením ju otvoríte. Krátkym stlačením skratky necháte prstenec otvorený a kliknete na stránku.",
            pages: "Stránky na prstenci", pagesHint: "Vyberte najviac osem.",
            release: "Pustite na otvorenie", click: "Kliknite na otvorenie")
        case .cs: return HaloStrings(toggle: "Prstenec Halo",
            caption: "Podržte zkratku, ukažte na stránku a puštěním ji otevřete. Krátkým stisknutím zkratky necháte prstenec otevřený a kliknete na stránku.",
            pages: "Stránky na prstenci", pagesHint: "Vyberte nejvýše osm.",
            release: "Pusťte pro otevření", click: "Klikněte pro otevření")
        case .de: return HaloStrings(toggle: "Halo-Ring",
            caption: "Halte den Kurzbefehl gedrückt, zeige auf eine Seite und lass los, um sie zu öffnen. Tippe den Kurzbefehl kurz an, damit der Ring offen bleibt, und klicke auf eine Seite.",
            pages: "Seiten auf dem Ring", pagesHint: "Wähle bis zu acht.",
            release: "Loslassen zum Öffnen", click: "Klicken zum Öffnen")
        case .fr: return HaloStrings(toggle: "Anneau Halo",
            caption: "Maintenez le raccourci, pointez une page et relâchez pour l’ouvrir. Appuyez brièvement sur le raccourci pour garder l’anneau ouvert et cliquez sur une page.",
            pages: "Pages de l’anneau", pagesHint: "Choisissez-en jusqu’à huit.",
            release: "Relâchez pour ouvrir", click: "Cliquez pour ouvrir")
        case .it: return HaloStrings(toggle: "Anello Halo",
            caption: "Tieni premuta la scorciatoia, punta una pagina e rilascia per aprirla. Premi brevemente la scorciatoia per lasciare l’anello aperto e fai clic su una pagina.",
            pages: "Pagine sull’anello", pagesHint: "Scegline fino a otto.",
            release: "Rilascia per aprire", click: "Fai clic per aprire")
        case .ja: return HaloStrings(toggle: "Haloリング",
            caption: "ショートカットを押したままページを指し、離すと開きます。ショートカットを短く押すとリングが開いたままになり、ページをクリックできます。",
            pages: "リングのページ", pagesHint: "最大8つまで選べます。",
            release: "離すと開きます", click: "クリックで開きます")
        case .ko: return HaloStrings(toggle: "Halo 링",
            caption: "단축키를 누른 채 페이지를 가리키고 손을 떼면 열립니다. 단축키를 짧게 누르면 링이 열린 채로 남아 페이지를 클릭할 수 있습니다.",
            pages: "링의 페이지", pagesHint: "최대 8개까지 선택하세요.",
            release: "손을 떼면 열립니다", click: "클릭하면 열립니다")
        case .zhHans: return HaloStrings(toggle: "Halo 圆环",
            caption: "按住快捷键，指向一个页面后松开即可打开。轻按快捷键可让圆环保持打开，然后点按页面。",
            pages: "圆环上的页面", pagesHint: "最多选择八个。",
            release: "松开即可打开", click: "点按即可打开")
        case .zhTW: return HaloStrings(toggle: "Halo 圓環",
            caption: "按住快速鍵，指向一個頁面後放開即可打開。輕按快速鍵可讓圓環保持打開，然後點按頁面。",
            pages: "圓環上的頁面", pagesHint: "最多選擇八個。",
            release: "放開即可打開", click: "點按即可打開")
        case .zhHK: return HaloStrings(toggle: "Halo 圓環",
            caption: "按住快速鍵，指向一個頁面後放開即可打開。輕按快速鍵可讓圓環保持打開，然後點按頁面。",
            pages: "圓環上的頁面", pagesHint: "最多選擇八個。",
            release: "放開即可打開", click: "點按即可打開")
        case .uk: return HaloStrings(toggle: "Кільце Halo",
            caption: "Утримуйте сполучення клавіш, наведіть на сторінку й відпустіть, щоб відкрити її. Натисніть сполучення коротко, щоб кільце лишилося відкритим, і клацніть сторінку.",
            pages: "Сторінки на кільці", pagesHint: "Виберіть до восьми.",
            release: "Відпустіть, щоб відкрити", click: "Клацніть, щоб відкрити")
        }
    }
}
