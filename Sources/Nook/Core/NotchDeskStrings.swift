// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct NotchDeskStrings {
    let windows: String
    let dock: String
    let mouse: String
    let keyboard: String
    let caption: String
}

extension FeatureStrings {
    static func notchDesk(_ language: AppLanguage) -> NotchDeskStrings {
        switch language {
        case .enUS: return NotchDeskStrings(windows: "Windows", dock: "Dock", mouse: "Mouse", keyboard: "Keyboard",
            caption: "Turn features for this part of your Mac on or off.")
        case .nl: return NotchDeskStrings(windows: "Vensters", dock: "Dock", mouse: "Muis", keyboard: "Toetsenbord",
            caption: "Zet functies voor dit deel van je Mac aan of uit.")
        case .ptBR: return NotchDeskStrings(windows: "Janelas", dock: "Dock", mouse: "Mouse", keyboard: "Teclado",
            caption: "Ative ou desative recursos desta parte do Mac.")
        case .tr: return NotchDeskStrings(windows: "Pencereler", dock: "Dock", mouse: "Fare", keyboard: "Klavye",
            caption: "Mac’inizin bu bölümündeki özellikleri açın veya kapatın.")
        case .ru: return NotchDeskStrings(windows: "Окна", dock: "Dock", mouse: "Мышь", keyboard: "Клавиатура",
            caption: "Включайте и выключайте функции этой части Mac.")
        case .es: return NotchDeskStrings(windows: "Ventanas", dock: "Dock", mouse: "Ratón", keyboard: "Teclado",
            caption: "Activa o desactiva funciones de esta parte del Mac.")
        case .sk: return NotchDeskStrings(windows: "Okná", dock: "Dock", mouse: "Myš", keyboard: "Klávesnica",
            caption: "Zapnite alebo vypnite funkcie tejto časti Macu.")
        case .de: return NotchDeskStrings(windows: "Fenster", dock: "Dock", mouse: "Maus", keyboard: "Tastatur",
            caption: "Funktionen für diesen Teil des Mac ein- oder ausschalten.")
        case .fr: return NotchDeskStrings(windows: "Fenêtres", dock: "Dock", mouse: "Souris", keyboard: "Clavier",
            caption: "Activez ou désactivez les fonctions de cette partie du Mac.")
        case .it: return NotchDeskStrings(windows: "Finestre", dock: "Dock", mouse: "Mouse", keyboard: "Tastiera",
            caption: "Attiva o disattiva le funzioni di questa parte del Mac.")
        case .ja: return NotchDeskStrings(windows: "ウインドウ", dock: "Dock", mouse: "マウス", keyboard: "キーボード",
            caption: "Macのこの部分の機能をオンまたはオフにします。")
        case .ko: return NotchDeskStrings(windows: "윈도우", dock: "Dock", mouse: "마우스", keyboard: "키보드",
            caption: "Mac의 이 영역 기능을 켜거나 끕니다.")
        case .zhHans: return NotchDeskStrings(windows: "窗口", dock: "程序坞", mouse: "鼠标", keyboard: "键盘",
            caption: "打开或关闭 Mac 这一部分的功能。")
        case .zhTW: return NotchDeskStrings(windows: "視窗", dock: "Dock", mouse: "滑鼠", keyboard: "鍵盤",
            caption: "開啟或關閉 Mac 這個部分的功能。")
        case .zhHK: return NotchDeskStrings(windows: "視窗", dock: "Dock", mouse: "滑鼠", keyboard: "鍵盤",
            caption: "開啟或關閉 Mac 這個部分的功能。")
        case .uk: return NotchDeskStrings(windows: "Вікна", dock: "Dock", mouse: "Миша", keyboard: "Клавіатура",
            caption: "Вмикайте та вимикайте функції цієї частини Mac.")
        case .cs: return NotchDeskStrings(windows: "Okna", dock: "Dock", mouse: "Myš", keyboard: "Klávesnice",
            caption: "Zapněte nebo vypněte funkce této části Macu.")
        case .ca: return NotchDeskStrings(windows: "Finestres", dock: "Dock", mouse: "Ratolí", keyboard: "Teclat",
            caption: "Activa o desactiva funcions d’aquesta part del Mac.")
        }
    }
}
