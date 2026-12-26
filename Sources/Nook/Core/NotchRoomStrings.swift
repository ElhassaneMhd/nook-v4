// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct NotchRoomStrings {
    let now: String
    let keep: String
    let play: String
    let desk: String
    let mac: String
    let search: String

    func title(_ room: NotchRoom) -> String {
        switch room {
        case .now: return now
        case .keep: return keep
        case .play: return play
        case .desk: return desk
        case .mac: return mac
        }
    }
}

extension FeatureStrings {
    static func notchRooms(_ language: AppLanguage) -> NotchRoomStrings {
        switch language {
        case .enUS: return NotchRoomStrings(now: "Now", keep: "Keep", play: "Play", desk: "Desk", mac: "Mac",
            search: "Search pages")
        case .nl: return NotchRoomStrings(now: "Nu", keep: "Bewaard", play: "Media", desk: "Bureau", mac: "Mac",
            search: "Zoek pagina’s")
        case .ptBR: return NotchRoomStrings(now: "Agora", keep: "Guardar", play: "Mídia", desk: "Mesa", mac: "Mac",
            search: "Buscar páginas")
        case .tr: return NotchRoomStrings(now: "Şimdi", keep: "Sakla", play: "Oynat", desk: "Masa", mac: "Mac",
            search: "Sayfalarda ara")
        case .ru: return NotchRoomStrings(now: "Сейчас", keep: "Архив", play: "Медиа", desk: "Стол", mac: "Mac",
            search: "Поиск страниц")
        case .es: return NotchRoomStrings(now: "Ahora", keep: "Guardar", play: "Medios", desk: "Mesa", mac: "Mac",
            search: "Buscar páginas")
        case .sk: return NotchRoomStrings(now: "Teraz", keep: "Uložené", play: "Médiá", desk: "Plocha", mac: "Mac",
            search: "Hľadať stránky")
        case .cs: return NotchRoomStrings(now: "Teď", keep: "Uložené", play: "Média", desk: "Plocha", mac: "Mac",
            search: "Hledat stránky")
        case .de: return NotchRoomStrings(now: "Jetzt", keep: "Ablage", play: "Medien", desk: "Tisch", mac: "Mac",
            search: "Seiten suchen")
        case .fr: return NotchRoomStrings(now: "Direct", keep: "Garder", play: "Médias", desk: "Bureau", mac: "Mac",
            search: "Rechercher une page")
        case .it: return NotchRoomStrings(now: "Ora", keep: "Tieni", play: "Media", desk: "Tavolo", mac: "Mac",
            search: "Cerca pagine")
        case .ja: return NotchRoomStrings(now: "今", keep: "保管", play: "再生", desk: "デスク", mac: "Mac",
            search: "ページを検索")
        case .ko: return NotchRoomStrings(now: "지금", keep: "보관", play: "재생", desk: "데스크", mac: "Mac",
            search: "페이지 검색")
        case .uk: return NotchRoomStrings(now: "Зараз", keep: "Архів", play: "Медіа", desk: "Стіл", mac: "Mac",
            search: "Пошук сторінок")
        case .zhHans: return NotchRoomStrings(now: "现在", keep: "收存", play: "播放", desk: "桌面", mac: "Mac",
            search: "搜索页面")
        case .zhTW: return NotchRoomStrings(now: "現在", keep: "收存", play: "播放", desk: "桌面", mac: "Mac",
            search: "搜尋頁面")
        case .zhHK: return NotchRoomStrings(now: "現在", keep: "收存", play: "播放", desk: "桌面", mac: "Mac",
            search: "搜尋頁面")
        case .ca: return NotchRoomStrings(now: "Ara", keep: "Desa", play: "Mèdia", desk: "Taula", mac: "Mac",
            search: "Cerca pàgines")
        }
    }
}
