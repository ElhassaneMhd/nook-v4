// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct NotchYouTubeStrings {
    let linkPrompt: String
    let blocked: String
    let openInBrowser: String
    let playInVideo: String
}

extension FeatureStrings {
    static func notchYouTube(_ language: AppLanguage) -> NotchYouTubeStrings {
        switch language {
        case .enUS: return NotchYouTubeStrings(
            linkPrompt: "Search YouTube or paste a link",
            blocked: "YouTube does not allow this video to play outside its site.",
            openInBrowser: "Open in Browser",
            playInVideo: "Play in Video")
        case .nl: return NotchYouTubeStrings(
            linkPrompt: "Zoek op YouTube of plak een link",
            blocked: "YouTube staat niet toe dat deze video buiten de site wordt afgespeeld.",
            openInBrowser: "Open in Browser",
            playInVideo: "Speel af in Video")
        case .ptBR: return NotchYouTubeStrings(
            linkPrompt: "Busque no YouTube ou cole um link",
            blocked: "O YouTube não permite reproduzir este vídeo fora do site.",
            openInBrowser: "Abrir no Navegador",
            playInVideo: "Reproduzir em Vídeo")
        case .tr: return NotchYouTubeStrings(
            linkPrompt: "YouTube’da ara veya bağlantı yapıştır",
            blocked: "YouTube bu videonun kendi sitesi dışında oynatılmasına izin vermiyor.",
            openInBrowser: "Tarayıcıda Aç",
            playInVideo: "Video’da Oynat")
        case .ru: return NotchYouTubeStrings(
            linkPrompt: "Поиск на YouTube или ссылка",
            blocked: "YouTube не разрешает воспроизводить это видео вне своего сайта.",
            openInBrowser: "Открыть в браузере",
            playInVideo: "Воспроизвести в «Видео»")
        case .es: return NotchYouTubeStrings(
            linkPrompt: "Busca en YouTube o pega un enlace",
            blocked: "YouTube no permite reproducir este vídeo fuera de su sitio.",
            openInBrowser: "Abrir en Navegador",
            playInVideo: "Reproducir en Vídeo")
        case .sk: return NotchYouTubeStrings(
            linkPrompt: "Hľadať na YouTube alebo vložiť odkaz",
            blocked: "YouTube nepovoľuje prehrať toto video mimo svojej stránky.",
            openInBrowser: "Otvoriť v prehliadači",
            playInVideo: "Prehrať vo Videu")
        case .cs: return NotchYouTubeStrings(
            linkPrompt: "Hledat na YouTube nebo vložit odkaz",
            blocked: "YouTube nepovoluje přehrát toto video mimo svůj web.",
            openInBrowser: "Otevřít v prohlížeči",
            playInVideo: "Přehrát ve Videu")
        case .de: return NotchYouTubeStrings(
            linkPrompt: "YouTube durchsuchen oder Link einfügen",
            blocked: "YouTube erlaubt nicht, dieses Video außerhalb der Website abzuspielen.",
            openInBrowser: "Im Browser öffnen",
            playInVideo: "In Video abspielen")
        case .fr: return NotchYouTubeStrings(
            linkPrompt: "Rechercher sur YouTube ou coller un lien",
            blocked: "YouTube n’autorise pas la lecture de cette vidéo hors de son site.",
            openInBrowser: "Ouvrir dans Navigateur",
            playInVideo: "Lire dans Vidéo")
        case .it: return NotchYouTubeStrings(
            linkPrompt: "Cerca su YouTube o incolla un link",
            blocked: "YouTube non consente di riprodurre questo video fuori dal suo sito.",
            openInBrowser: "Apri in Browser",
            playInVideo: "Riproduci in Video")
        case .ja: return NotchYouTubeStrings(
            linkPrompt: "YouTubeを検索、またはリンクをペースト",
            blocked: "このビデオはYouTubeのサイト以外での再生が許可されていません。",
            openInBrowser: "ブラウザで開く",
            playInVideo: "ビデオで再生")
        case .ko: return NotchYouTubeStrings(
            linkPrompt: "YouTube 검색 또는 링크 붙여넣기",
            blocked: "YouTube에서 이 비디오를 사이트 밖에서 재생하도록 허용하지 않습니다.",
            openInBrowser: "브라우저에서 열기",
            playInVideo: "비디오에서 재생")
        case .uk: return NotchYouTubeStrings(
            linkPrompt: "Пошук на YouTube або посилання",
            blocked: "YouTube не дозволяє відтворювати це відео поза своїм сайтом.",
            openInBrowser: "Відкрити в браузері",
            playInVideo: "Відтворити у «Відео»")
        case .zhHans: return NotchYouTubeStrings(
            linkPrompt: "搜索 YouTube 或粘贴链接",
            blocked: "YouTube 不允许在其网站之外播放此视频。",
            openInBrowser: "在浏览器中打开",
            playInVideo: "在视频中播放")
        case .zhTW: return NotchYouTubeStrings(
            linkPrompt: "搜尋 YouTube 或貼上連結",
            blocked: "YouTube 不允許在其網站以外播放這部影片。",
            openInBrowser: "在瀏覽器中打開",
            playInVideo: "在影片中播放")
        case .zhHK: return NotchYouTubeStrings(
            linkPrompt: "搜尋 YouTube 或貼上連結",
            blocked: "YouTube 不容許在其網站以外播放此影片。",
            openInBrowser: "在瀏覽器中打開",
            playInVideo: "在影片中播放")
        case .ca: return NotchYouTubeStrings(
            linkPrompt: "Cerca a YouTube o enganxa un enllaç",
            blocked: "YouTube no permet reproduir aquest vídeo fora del seu lloc web.",
            openInBrowser: "Obre al Navegador",
            playInVideo: "Reprodueix a Vídeo")
        }
    }
}
