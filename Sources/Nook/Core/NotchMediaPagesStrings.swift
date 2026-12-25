// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct NotchMediaPagesStrings {
    let browserTitle: String
    let browserCaption: String
    let videoTitle: String
    let videoCaption: String
    let address: String
    let back: String
    let forward: String
    let reload: String
    let openVideo: String
    let dropVideo: String
    let stopVideo: String
}

extension FeatureStrings {
    static func notchMediaPages(_ language: AppLanguage) -> NotchMediaPagesStrings {
        switch language {
        case .enUS: return NotchMediaPagesStrings(
            browserTitle: "Browser",
            browserCaption: "A small browser for quick lookups. It keeps its own logins, separate from Safari.",
            videoTitle: "Video",
            videoCaption: "Play a video file or a video link, and keep listening when the island closes.",
            address: "Search or enter address",
            back: "Back",
            forward: "Forward",
            reload: "Reload",
            openVideo: "Open Video…",
            dropVideo: "Drop a video here",
            stopVideo: "Stop video")
        case .nl: return NotchMediaPagesStrings(
            browserTitle: "Browser",
            browserCaption: "Een kleine browser om snel iets op te zoeken. Hij bewaart eigen aanmeldingen, los van Safari.",
            videoTitle: "Video",
            videoCaption: "Speel een videobestand of videolink af en blijf luisteren als het eiland sluit.",
            address: "Zoek of voer adres in",
            back: "Terug",
            forward: "Vooruit",
            reload: "Herlaad",
            openVideo: "Open video…",
            dropVideo: "Sleep hier een video naartoe",
            stopVideo: "Stop video")
        case .ptBR: return NotchMediaPagesStrings(
            browserTitle: "Navegador",
            browserCaption: "Um pequeno navegador para consultas rápidas. Ele guarda os próprios logins, separados do Safari.",
            videoTitle: "Vídeo",
            videoCaption: "Reproduza um arquivo ou link de vídeo e continue ouvindo quando a ilha fechar.",
            address: "Pesquise ou digite o endereço",
            back: "Voltar",
            forward: "Avançar",
            reload: "Recarregar",
            openVideo: "Abrir vídeo…",
            dropVideo: "Solte um vídeo aqui",
            stopVideo: "Parar vídeo")
        case .tr: return NotchMediaPagesStrings(
            browserTitle: "Tarayıcı",
            browserCaption: "Hızlı aramalar için küçük bir tarayıcı. Safari’den ayrı, kendi oturumlarını saklar.",
            videoTitle: "Video",
            videoCaption: "Bir video dosyasını veya bağlantısını oynatın, ada kapanınca dinlemeye devam edin.",
            address: "Ara veya adres gir",
            back: "Geri",
            forward: "İleri",
            reload: "Yenile",
            openVideo: "Video Aç…",
            dropVideo: "Videoyu buraya bırakın",
            stopVideo: "Videoyu durdur")
        case .ru: return NotchMediaPagesStrings(
            browserTitle: "Браузер",
            browserCaption: "Небольшой браузер для быстрого поиска. Хранит собственные входы отдельно от Safari.",
            videoTitle: "Видео",
            videoCaption: "Воспроизводите видеофайл или ссылку и продолжайте слушать, когда остров закрыт.",
            address: "Поиск или адрес",
            back: "Назад",
            forward: "Вперёд",
            reload: "Обновить",
            openVideo: "Открыть видео…",
            dropVideo: "Перетащите видео сюда",
            stopVideo: "Остановить видео")
        case .es: return NotchMediaPagesStrings(
            browserTitle: "Navegador",
            browserCaption: "Un pequeño navegador para búsquedas rápidas. Guarda sus propios inicios de sesión, aparte de Safari.",
            videoTitle: "Vídeo",
            videoCaption: "Reproduce un archivo o enlace de vídeo y sigue escuchando cuando la isla se cierre.",
            address: "Busca o escribe una dirección",
            back: "Atrás",
            forward: "Adelante",
            reload: "Recargar",
            openVideo: "Abrir vídeo…",
            dropVideo: "Suelta un vídeo aquí",
            stopVideo: "Detener vídeo")
        case .sk: return NotchMediaPagesStrings(
            browserTitle: "Prehliadač",
            browserCaption: "Malý prehliadač na rýchle vyhľadávanie. Má vlastné prihlásenia, oddelené od Safari.",
            videoTitle: "Video",
            videoCaption: "Prehrajte video súbor alebo odkaz a počúvajte ďalej, aj keď sa ostrov zavrie.",
            address: "Hľadať alebo zadať adresu",
            back: "Späť",
            forward: "Dopredu",
            reload: "Načítať znova",
            openVideo: "Otvoriť video…",
            dropVideo: "Pustite sem video",
            stopVideo: "Zastaviť video")
        case .cs: return NotchMediaPagesStrings(
            browserTitle: "Prohlížeč",
            browserCaption: "Malý prohlížeč pro rychlé vyhledávání. Má vlastní přihlášení, oddělená od Safari.",
            videoTitle: "Video",
            videoCaption: "Přehrajte videosoubor nebo odkaz a poslouchejte dál, i když se ostrov zavře.",
            address: "Hledat nebo zadat adresu",
            back: "Zpět",
            forward: "Vpřed",
            reload: "Načíst znovu",
            openVideo: "Otevřít video…",
            dropVideo: "Přetáhněte sem video",
            stopVideo: "Zastavit video")
        case .de: return NotchMediaPagesStrings(
            browserTitle: "Browser",
            browserCaption: "Ein kleiner Browser für schnelles Nachschlagen. Er hat eigene Anmeldungen, getrennt von Safari.",
            videoTitle: "Video",
            videoCaption: "Spiele eine Videodatei oder einen Videolink ab und hör weiter zu, wenn die Insel schließt.",
            address: "Suchen oder Adresse eingeben",
            back: "Zurück",
            forward: "Vorwärts",
            reload: "Neu laden",
            openVideo: "Video öffnen …",
            dropVideo: "Video hier ablegen",
            stopVideo: "Video stoppen")
        case .fr: return NotchMediaPagesStrings(
            browserTitle: "Navigateur",
            browserCaption: "Un petit navigateur pour les recherches rapides. Il garde ses propres connexions, séparées de Safari.",
            videoTitle: "Vidéo",
            videoCaption: "Lisez un fichier ou un lien vidéo, et continuez d’écouter quand l’île se ferme.",
            address: "Rechercher ou saisir une adresse",
            back: "Précédent",
            forward: "Suivant",
            reload: "Actualiser",
            openVideo: "Ouvrir une vidéo…",
            dropVideo: "Déposez une vidéo ici",
            stopVideo: "Arrêter la vidéo")
        case .it: return NotchMediaPagesStrings(
            browserTitle: "Browser",
            browserCaption: "Un piccolo browser per ricerche veloci. Conserva i propri accessi, separati da Safari.",
            videoTitle: "Video",
            videoCaption: "Riproduci un file o un link video e continua ad ascoltare quando l’isola si chiude.",
            address: "Cerca o inserisci indirizzo",
            back: "Indietro",
            forward: "Avanti",
            reload: "Ricarica",
            openVideo: "Apri video…",
            dropVideo: "Trascina qui un video",
            stopVideo: "Interrompi video")
        case .ja: return NotchMediaPagesStrings(
            browserTitle: "ブラウザ",
            browserCaption: "すばやく調べるための小さなブラウザ。ログイン情報はSafariとは別に保存されます。",
            videoTitle: "ビデオ",
            videoCaption: "ビデオファイルやリンクを再生し、アイランドを閉じても音声を聴き続けられます。",
            address: "検索またはアドレスを入力",
            back: "戻る",
            forward: "進む",
            reload: "再読み込み",
            openVideo: "ビデオを開く…",
            dropVideo: "ここにビデオをドロップ",
            stopVideo: "ビデオを停止")
        case .ko: return NotchMediaPagesStrings(
            browserTitle: "브라우저",
            browserCaption: "빠르게 찾아볼 수 있는 작은 브라우저입니다. Safari와 별도로 자체 로그인을 저장합니다.",
            videoTitle: "비디오",
            videoCaption: "비디오 파일이나 링크를 재생하고, 아일랜드가 닫혀도 계속 들을 수 있습니다.",
            address: "검색 또는 주소 입력",
            back: "뒤로",
            forward: "앞으로",
            reload: "새로고침",
            openVideo: "비디오 열기…",
            dropVideo: "여기에 비디오를 놓으세요",
            stopVideo: "비디오 정지")
        case .uk: return NotchMediaPagesStrings(
            browserTitle: "Браузер",
            browserCaption: "Невеликий браузер для швидкого пошуку. Зберігає власні входи окремо від Safari.",
            videoTitle: "Відео",
            videoCaption: "Відтворюйте відеофайл або посилання й слухайте далі, коли острів закрито.",
            address: "Пошук або адреса",
            back: "Назад",
            forward: "Вперед",
            reload: "Оновити",
            openVideo: "Відкрити відео…",
            dropVideo: "Перетягніть відео сюди",
            stopVideo: "Зупинити відео")
        case .zhHans: return NotchMediaPagesStrings(
            browserTitle: "浏览器",
            browserCaption: "用于快速查询的小型浏览器。它保存自己的登录信息，与 Safari 分开。",
            videoTitle: "视频",
            videoCaption: "播放视频文件或视频链接，岛屿关闭后仍可继续收听。",
            address: "搜索或输入网址",
            back: "后退",
            forward: "前进",
            reload: "重新载入",
            openVideo: "打开视频…",
            dropVideo: "将视频拖到这里",
            stopVideo: "停止视频")
        case .zhTW: return NotchMediaPagesStrings(
            browserTitle: "瀏覽器",
            browserCaption: "用於快速查詢的小型瀏覽器。它會保存自己的登入資訊，與 Safari 分開。",
            videoTitle: "影片",
            videoCaption: "播放影片檔案或影片連結，島嶼關閉後仍可繼續收聽。",
            address: "搜尋或輸入網址",
            back: "上一頁",
            forward: "下一頁",
            reload: "重新載入",
            openVideo: "打開影片⋯",
            dropVideo: "將影片拖到這裡",
            stopVideo: "停止影片")
        case .zhHK: return NotchMediaPagesStrings(
            browserTitle: "瀏覽器",
            browserCaption: "用於快速查詢的小型瀏覽器。它會儲存自己的登入資料，與 Safari 分開。",
            videoTitle: "影片",
            videoCaption: "播放影片檔案或影片連結，島嶼關閉後仍可繼續收聽。",
            address: "搜尋或輸入網址",
            back: "上一頁",
            forward: "下一頁",
            reload: "重新載入",
            openVideo: "打開影片⋯",
            dropVideo: "將影片拖放到這裡",
            stopVideo: "停止影片")
        case .ca: return NotchMediaPagesStrings(
            browserTitle: "Navegador",
            browserCaption: "Un navegador petit per a consultes ràpides. Desa els seus propis inicis de sessió, separats del Safari.",
            videoTitle: "Vídeo",
            videoCaption: "Reprodueix un fitxer o un enllaç de vídeo i continua escoltant quan l’illa es tanqui.",
            address: "Cerca o escriu una adreça",
            back: "Enrere",
            forward: "Endavant",
            reload: "Torna a carregar",
            openVideo: "Obre un vídeo…",
            dropVideo: "Deixa anar un vídeo aquí",
            stopVideo: "Atura el vídeo")
        }
    }
}
