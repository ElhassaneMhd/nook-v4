// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct NotchYouTubeStrings {
    let linkPrompt: String
    let linkInvalid: String
    let blocked: String
    let openInBrowser: String
    let playInVideo: String
}

extension FeatureStrings {
    static func notchYouTube(_ language: AppLanguage) -> NotchYouTubeStrings {
        switch language {
        case .enUS: return NotchYouTubeStrings(
            linkPrompt: "YouTube or video link",
            linkInvalid: "That is not a YouTube or video link.",
            blocked: "YouTube does not allow this video to play outside its site.",
            openInBrowser: "Open in Browser",
            playInVideo: "Play in Video")
        case .nl: return NotchYouTubeStrings(
            linkPrompt: "YouTube- of videolink",
            linkInvalid: "Dat is geen YouTube- of videolink.",
            blocked: "YouTube staat niet toe dat deze video buiten de site wordt afgespeeld.",
            openInBrowser: "Open in Browser",
            playInVideo: "Speel af in Video")
        case .ptBR: return NotchYouTubeStrings(
            linkPrompt: "Link do YouTube ou de vídeo",
            linkInvalid: "Isso não é um link do YouTube nem de vídeo.",
            blocked: "O YouTube não permite reproduzir este vídeo fora do site.",
            openInBrowser: "Abrir no Navegador",
            playInVideo: "Reproduzir em Vídeo")
        case .tr: return NotchYouTubeStrings(
            linkPrompt: "YouTube veya video bağlantısı",
            linkInvalid: "Bu bir YouTube veya video bağlantısı değil.",
            blocked: "YouTube bu videonun kendi sitesi dışında oynatılmasına izin vermiyor.",
            openInBrowser: "Tarayıcıda Aç",
            playInVideo: "Video’da Oynat")
        case .ru: return NotchYouTubeStrings(
            linkPrompt: "Ссылка на YouTube или видео",
            linkInvalid: "Это не ссылка на YouTube или видео.",
            blocked: "YouTube не разрешает воспроизводить это видео вне своего сайта.",
            openInBrowser: "Открыть в браузере",
            playInVideo: "Воспроизвести в «Видео»")
        case .es: return NotchYouTubeStrings(
            linkPrompt: "Enlace de YouTube o de vídeo",
            linkInvalid: "Eso no es un enlace de YouTube ni de vídeo.",
            blocked: "YouTube no permite reproducir este vídeo fuera de su sitio.",
            openInBrowser: "Abrir en Navegador",
            playInVideo: "Reproducir en Vídeo")
        case .sk: return NotchYouTubeStrings(
            linkPrompt: "Odkaz na YouTube alebo video",
            linkInvalid: "Toto nie je odkaz na YouTube ani na video.",
            blocked: "YouTube nepovoľuje prehrať toto video mimo svojej stránky.",
            openInBrowser: "Otvoriť v prehliadači",
            playInVideo: "Prehrať vo Videu")
        case .cs: return NotchYouTubeStrings(
            linkPrompt: "Odkaz na YouTube nebo video",
            linkInvalid: "Tohle není odkaz na YouTube ani na video.",
            blocked: "YouTube nepovoluje přehrát toto video mimo svůj web.",
            openInBrowser: "Otevřít v prohlížeči",
            playInVideo: "Přehrát ve Videu")
        case .de: return NotchYouTubeStrings(
            linkPrompt: "YouTube- oder Videolink",
            linkInvalid: "Das ist kein YouTube- oder Videolink.",
            blocked: "YouTube erlaubt nicht, dieses Video außerhalb der Website abzuspielen.",
            openInBrowser: "Im Browser öffnen",
            playInVideo: "In Video abspielen")
        case .fr: return NotchYouTubeStrings(
            linkPrompt: "Lien YouTube ou vidéo",
            linkInvalid: "Ce n’est pas un lien YouTube ou vidéo.",
            blocked: "YouTube n’autorise pas la lecture de cette vidéo hors de son site.",
            openInBrowser: "Ouvrir dans Navigateur",
            playInVideo: "Lire dans Vidéo")
        case .it: return NotchYouTubeStrings(
            linkPrompt: "Link di YouTube o di un video",
            linkInvalid: "Questo non è un link di YouTube o di un video.",
            blocked: "YouTube non consente di riprodurre questo video fuori dal suo sito.",
            openInBrowser: "Apri in Browser",
            playInVideo: "Riproduci in Video")
        case .ja: return NotchYouTubeStrings(
            linkPrompt: "YouTubeまたはビデオのリンク",
            linkInvalid: "YouTubeまたはビデオのリンクではありません。",
            blocked: "このビデオはYouTubeのサイト以外での再生が許可されていません。",
            openInBrowser: "ブラウザで開く",
            playInVideo: "ビデオで再生")
        case .ko: return NotchYouTubeStrings(
            linkPrompt: "YouTube 또는 비디오 링크",
            linkInvalid: "YouTube 또는 비디오 링크가 아닙니다.",
            blocked: "YouTube에서 이 비디오를 사이트 밖에서 재생하도록 허용하지 않습니다.",
            openInBrowser: "브라우저에서 열기",
            playInVideo: "비디오에서 재생")
        case .uk: return NotchYouTubeStrings(
            linkPrompt: "Посилання на YouTube або відео",
            linkInvalid: "Це не посилання на YouTube або відео.",
            blocked: "YouTube не дозволяє відтворювати це відео поза своїм сайтом.",
            openInBrowser: "Відкрити в браузері",
            playInVideo: "Відтворити у «Відео»")
        case .zhHans: return NotchYouTubeStrings(
            linkPrompt: "YouTube 或视频链接",
            linkInvalid: "这不是 YouTube 或视频链接。",
            blocked: "YouTube 不允许在其网站之外播放此视频。",
            openInBrowser: "在浏览器中打开",
            playInVideo: "在视频中播放")
        case .zhTW: return NotchYouTubeStrings(
            linkPrompt: "YouTube 或影片連結",
            linkInvalid: "這不是 YouTube 或影片連結。",
            blocked: "YouTube 不允許在其網站以外播放這部影片。",
            openInBrowser: "在瀏覽器中打開",
            playInVideo: "在影片中播放")
        case .zhHK: return NotchYouTubeStrings(
            linkPrompt: "YouTube 或影片連結",
            linkInvalid: "這不是 YouTube 或影片連結。",
            blocked: "YouTube 不容許在其網站以外播放此影片。",
            openInBrowser: "在瀏覽器中打開",
            playInVideo: "在影片中播放")
        case .ca: return NotchYouTubeStrings(
            linkPrompt: "Enllaç de YouTube o de vídeo",
            linkInvalid: "Això no és un enllaç de YouTube ni de vídeo.",
            blocked: "YouTube no permet reproduir aquest vídeo fora del seu lloc web.",
            openInBrowser: "Obre al Navegador",
            playInVideo: "Reprodueix a Vídeo")
        }
    }
}
