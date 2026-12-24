// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

struct NotchStyleStrings {
    let title: String
    let caption: String
    let blossom: String
    let glass: String

    /// Dark and Light reuse the app's own appearance names.
    func name(_ style: NotchStyle, _ language: AppLanguage) -> String {
        switch style {
        case .dark: return FeatureStrings.appearance(language).dark
        case .light: return FeatureStrings.appearance(language).light
        case .blossom: return blossom
        case .glass: return glass
        }
    }
}

extension FeatureStrings {
    static func notchStyle(_ language: AppLanguage) -> NotchStyleStrings {
        switch language {
        case .enUS: return NotchStyleStrings(title: "Island style",
            caption: "The open island takes the style. The bar around the camera stays black.",
            blossom: "Blossom", glass: "Glass")
        case .nl: return NotchStyleStrings(title: "Stijl van het eiland",
            caption: "Het geopende eiland krijgt de stijl. De balk rond de camera blijft zwart.",
            blossom: "Bloesem", glass: "Glas")
        case .ptBR: return NotchStyleStrings(title: "Estilo da ilha",
            caption: "A ilha aberta usa o estilo. A barra ao redor da câmera continua preta.",
            blossom: "Flor", glass: "Vidro")
        case .tr: return NotchStyleStrings(title: "Ada stili",
            caption: "Açık ada stili alır. Kameranın çevresindeki çubuk siyah kalır.",
            blossom: "Çiçek", glass: "Cam")
        case .ru: return NotchStyleStrings(title: "Стиль острова",
            caption: "Открытый остров принимает стиль. Полоса вокруг камеры остаётся чёрной.",
            blossom: "Цветение", glass: "Стекло")
        case .es: return NotchStyleStrings(title: "Estilo de la isla",
            caption: "La isla abierta adopta el estilo. La barra alrededor de la cámara sigue negra.",
            blossom: "Flor", glass: "Cristal")
        case .ca: return NotchStyleStrings(title: "Estil de l’illa",
            caption: "L’illa oberta adopta l’estil. La barra al voltant de la càmera continua negra.",
            blossom: "Flor", glass: "Vidre")
        case .sk: return NotchStyleStrings(title: "Štýl ostrova",
            caption: "Otvorený ostrov prevezme štýl. Pruh okolo kamery zostáva čierny.",
            blossom: "Kvet", glass: "Sklo")
        case .cs: return NotchStyleStrings(title: "Styl ostrova",
            caption: "Otevřený ostrov převezme styl. Pruh kolem kamery zůstává černý.",
            blossom: "Květ", glass: "Sklo")
        case .de: return NotchStyleStrings(title: "Stil der Insel",
            caption: "Die geöffnete Insel übernimmt den Stil. Die Leiste um die Kamera bleibt schwarz.",
            blossom: "Blüte", glass: "Glas")
        case .fr: return NotchStyleStrings(title: "Style de l’île",
            caption: "L’île ouverte prend le style. La barre autour de la caméra reste noire.",
            blossom: "Floraison", glass: "Verre")
        case .it: return NotchStyleStrings(title: "Stile dell’isola",
            caption: "L’isola aperta prende lo stile. La barra intorno alla fotocamera resta nera.",
            blossom: "Fiore", glass: "Vetro")
        case .ja: return NotchStyleStrings(title: "アイランドのスタイル",
            caption: "開いたアイランドにスタイルが適用されます。カメラ周りのバーは黒のままです。",
            blossom: "ブロッサム", glass: "ガラス")
        case .ko: return NotchStyleStrings(title: "아일랜드 스타일",
            caption: "열린 아일랜드에 스타일이 적용됩니다. 카메라 주변 막대는 검은색으로 유지됩니다.",
            blossom: "블라섬", glass: "유리")
        case .zhHans: return NotchStyleStrings(title: "灵动岛样式",
            caption: "展开的灵动岛使用该样式。摄像头周围的横条保持黑色。",
            blossom: "花开", glass: "玻璃")
        case .zhTW: return NotchStyleStrings(title: "動態島樣式",
            caption: "展開的動態島會使用此樣式。相機周圍的橫條維持黑色。",
            blossom: "花開", glass: "玻璃")
        case .zhHK: return NotchStyleStrings(title: "動態島樣式",
            caption: "展開的動態島會使用此樣式。相機周圍的橫條維持黑色。",
            blossom: "花開", glass: "玻璃")
        case .uk: return NotchStyleStrings(title: "Стиль острова",
            caption: "Відкритий острів набуває стилю. Смуга довкола камери лишається чорною.",
            blossom: "Цвітіння", glass: "Скло")
        }
    }
}
