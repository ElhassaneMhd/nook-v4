// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct NotchFeaturePageStrings {
    let windows: String
    let dock: String
    let mouse: String
    let keyboard: String
    let helpers: String
    let sound: String
    let display: String
    let upkeep: String
    let caption: String
}

extension FeatureStrings {
    static func notchFeaturePages(_ language: AppLanguage) -> NotchFeaturePageStrings {
        switch language {
        case .enUS: return NotchFeaturePageStrings(windows: "Windows", dock: "Dock", mouse: "Mouse", keyboard: "Keyboard",
            helpers: "Helpers", sound: "Sound", display: "Display", upkeep: "Upkeep",
            caption: "Turn features for this part of your Mac on or off.")
        case .nl: return NotchFeaturePageStrings(windows: "Vensters", dock: "Dock", mouse: "Muis", keyboard: "Toetsenbord",
            helpers: "Hulpjes", sound: "Geluid", display: "Scherm", upkeep: "Onderhoud",
            caption: "Zet functies voor dit deel van je Mac aan of uit.")
        case .ptBR: return NotchFeaturePageStrings(windows: "Janelas", dock: "Dock", mouse: "Mouse", keyboard: "Teclado",
            helpers: "Ajudantes", sound: "Som", display: "Tela", upkeep: "Manutenção",
            caption: "Ative ou desative recursos desta parte do Mac.")
        case .tr: return NotchFeaturePageStrings(windows: "Pencereler", dock: "Dock", mouse: "Fare", keyboard: "Klavye",
            helpers: "Yardımcılar", sound: "Ses", display: "Ekran", upkeep: "Bakım",
            caption: "Mac’inizin bu bölümündeki özellikleri açın veya kapatın.")
        case .ru: return NotchFeaturePageStrings(windows: "Окна", dock: "Dock", mouse: "Мышь", keyboard: "Клавиатура",
            helpers: "Помощники", sound: "Звук", display: "Экран", upkeep: "Уход",
            caption: "Включайте и выключайте функции этой части Mac.")
        case .es: return NotchFeaturePageStrings(windows: "Ventanas", dock: "Dock", mouse: "Ratón", keyboard: "Teclado",
            helpers: "Ayudas", sound: "Sonido", display: "Pantalla", upkeep: "Mantenimiento",
            caption: "Activa o desactiva funciones de esta parte del Mac.")
        case .sk: return NotchFeaturePageStrings(windows: "Okná", dock: "Dock", mouse: "Myš", keyboard: "Klávesnica",
            helpers: "Pomocníci", sound: "Zvuk", display: "Displej", upkeep: "Údržba",
            caption: "Zapnite alebo vypnite funkcie tejto časti Macu.")
        case .de: return NotchFeaturePageStrings(windows: "Fenster", dock: "Dock", mouse: "Maus", keyboard: "Tastatur",
            helpers: "Helfer", sound: "Ton", display: "Anzeige", upkeep: "Pflege",
            caption: "Funktionen für diesen Teil des Mac ein- oder ausschalten.")
        case .fr: return NotchFeaturePageStrings(windows: "Fenêtres", dock: "Dock", mouse: "Souris", keyboard: "Clavier",
            helpers: "Aides", sound: "Son", display: "Écran", upkeep: "Entretien",
            caption: "Activez ou désactivez les fonctions de cette partie du Mac.")
        case .it: return NotchFeaturePageStrings(windows: "Finestre", dock: "Dock", mouse: "Mouse", keyboard: "Tastiera",
            helpers: "Aiuti", sound: "Suono", display: "Schermo", upkeep: "Manutenzione",
            caption: "Attiva o disattiva le funzioni di questa parte del Mac.")
        case .ja: return NotchFeaturePageStrings(windows: "ウインドウ", dock: "Dock", mouse: "マウス", keyboard: "キーボード",
            helpers: "ヘルパー", sound: "サウンド", display: "ディスプレイ", upkeep: "メンテナンス",
            caption: "Macのこの部分の機能をオンまたはオフにします。")
        case .ko: return NotchFeaturePageStrings(windows: "윈도우", dock: "Dock", mouse: "마우스", keyboard: "키보드",
            helpers: "도우미", sound: "사운드", display: "디스플레이", upkeep: "관리",
            caption: "Mac의 이 영역 기능을 켜거나 끕니다.")
        case .zhHans: return NotchFeaturePageStrings(windows: "窗口", dock: "程序坞", mouse: "鼠标", keyboard: "键盘",
            helpers: "助手", sound: "声音", display: "显示器", upkeep: "维护",
            caption: "打开或关闭 Mac 这一部分的功能。")
        case .zhTW: return NotchFeaturePageStrings(windows: "視窗", dock: "Dock", mouse: "滑鼠", keyboard: "鍵盤",
            helpers: "輔助工具", sound: "聲音", display: "顯示器", upkeep: "維護",
            caption: "開啟或關閉 Mac 這個部分的功能。")
        case .zhHK: return NotchFeaturePageStrings(windows: "視窗", dock: "Dock", mouse: "滑鼠", keyboard: "鍵盤",
            helpers: "輔助工具", sound: "聲音", display: "顯示器", upkeep: "維護",
            caption: "開啟或關閉 Mac 這個部分的功能。")
        case .uk: return NotchFeaturePageStrings(windows: "Вікна", dock: "Dock", mouse: "Миша", keyboard: "Клавіатура",
            helpers: "Помічники", sound: "Звук", display: "Екран", upkeep: "Догляд",
            caption: "Вмикайте та вимикайте функції цієї частини Mac.")
        case .cs: return NotchFeaturePageStrings(windows: "Okna", dock: "Dock", mouse: "Myš", keyboard: "Klávesnice",
            helpers: "Pomocníci", sound: "Zvuk", display: "Displej", upkeep: "Údržba",
            caption: "Zapněte nebo vypněte funkce této části Macu.")
        case .ca: return NotchFeaturePageStrings(windows: "Finestres", dock: "Dock", mouse: "Ratolí", keyboard: "Teclat",
            helpers: "Ajudes", sound: "So", display: "Pantalla", upkeep: "Manteniment",
            caption: "Activa o desactiva funcions d’aquesta part del Mac.")
        }
    }
}
