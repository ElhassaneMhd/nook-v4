// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The labels the Command Bar link editor shares with the old snippet editor.
struct SnippetFeatureStrings {
    let nameLabel: String
    let saveButton: String
}

extension FeatureStrings {
    static func snippets(_ language: AppLanguage) -> SnippetFeatureStrings {
        switch language {
        case .enUS: return .enUS
        case .nl: return .nl
        case .ptBR: return .ptBR
        case .tr: return .tr
        case .ru: return .ru
        case .es: return .es
        case .ca: return .ca
        case .sk: return .sk
        case .cs: return .cs
        case .de: return .de
        case .fr: return .fr
        case .it: return .it
        case .ja: return .ja
        case .ko: return .ko
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        case .uk: return .uk
        }
    }
}

extension SnippetFeatureStrings {
    static let ko = SnippetFeatureStrings(nameLabel: "이름", saveButton: "저장")
    static let uk = SnippetFeatureStrings(nameLabel: "Назва", saveButton: "Зберегти")
    static let enUS = SnippetFeatureStrings(nameLabel: "Name", saveButton: "Save")
    static let nl = SnippetFeatureStrings(nameLabel: "Naam", saveButton: "Bewaar")
    static let ptBR = SnippetFeatureStrings(nameLabel: "Nome", saveButton: "Salvar")
    static let tr = SnippetFeatureStrings(nameLabel: "Ad", saveButton: "Kaydet")
    static let ru = SnippetFeatureStrings(nameLabel: "Название", saveButton: "Сохранить")
    static let es = SnippetFeatureStrings(nameLabel: "Nombre", saveButton: "Guardar")
    static let ca = SnippetFeatureStrings(nameLabel: "Nom", saveButton: "Desa")
    static let sk = SnippetFeatureStrings(nameLabel: "Názov", saveButton: "Uložiť")
    static let cs = SnippetFeatureStrings(nameLabel: "Název", saveButton: "Uložit")
    static let de = SnippetFeatureStrings(nameLabel: "Name", saveButton: "Sichern")
    static let fr = SnippetFeatureStrings(nameLabel: "Nom", saveButton: "Enregistrer")
    static let it = SnippetFeatureStrings(nameLabel: "Nome", saveButton: "Salva")
    static let ja = SnippetFeatureStrings(nameLabel: "名前", saveButton: "保存")
    static let zhHans = SnippetFeatureStrings(nameLabel: "名称", saveButton: "保存")
    static let zhTW = SnippetFeatureStrings(nameLabel: "名稱", saveButton: "儲存")
    static let zhHK = SnippetFeatureStrings(nameLabel: "名稱", saveButton: "儲存")
}
