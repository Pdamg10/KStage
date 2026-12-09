.pragma library

/*
 * KStage Extensible Pixel-Art Pet Catalog (16x16 grid base)
 *
 * Adding future characters (Anime, Series, Movies, D&D, etc.):
 * Append a new object to PET_CATALOG with:
 *   - id: unique string key
 *   - name: display label
 *   - category: "Animales" | "Anime" | "Series" | "Películas" | "Fantasía"
 *   - palette: map of 1-char token -> hex color (use "ACCENT" to inherit widget accentColor)
 *   - eyes: array of [x, y] pixel coordinates for dynamic blink/happy/sleepy expressions
 *   - blush: array of [x, y] pixel coordinates for rosy cheeks
 *   - grid: 16 strings of length 16 (base idle pose)
 *   - walkShiftY (optional): slight bounce/paw animation metadata
 */

var PET_CATALOG = [
    {
        id: "cat",
        name: "Gato",
        category: "Animales",
        palette: {
            "o": "#1e1b2e",
            "1": "#f8fafc",
            "2": "#e2e8f0",
            "p": "#fda4af",
            "e": "#1e1b2e",
            "n": "#fb7185"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "................",
            "................",
            "...oo......oo...",
            "..o1po....op1o..",
            "..o11oooooo11o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1p11nn11p1o..",
            "...o11111111o.o.",
            "...o21111112oo1o",
            "...o2111111112o.",
            "....o2111112oo..",
            "....oo2o..o2oo..",
            ".....oo....oo..."
        ]
    },
    {
        id: "black_cat",
        name: "Gato Negro",
        category: "Animales",
        palette: {
            "o": "#09080f",
            "1": "#232034",
            "2": "#35314d",
            "p": "#c084fc",
            "e": "#fde047",
            "n": "#f472b6"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "................",
            "................",
            "...oo......oo...",
            "..o1po....op1o..",
            "..o11oooooo11o..",
            "..o1111221111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1111nn1111o..",
            "...o11111111o.o.",
            "...o21111111oo1o",
            "...o1111111112o.",
            "....o1111112oo..",
            "....oo1o..o1oo..",
            ".....oo....oo..."
        ]
    },
    {
        id: "dog",
        name: "Perrito Shiba",
        category: "Animales",
        palette: {
            "o": "#2c1a10",
            "1": "#f59e0b",
            "2": "#d97706",
            "w": "#fef3c7",
            "e": "#1e1b2e",
            "n": "#1e1b2e",
            "p": "#fb7185"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "................",
            "................",
            "..ooo......ooo..",
            "..o21o....o12o..",
            "..o11oooooo11o..",
            "..o1111111111o..",
            "..o11w1111w11o..",
            "..o1111111111o..",
            "..o11e1ww1e11o..",
            "..o1wwwwwwww1o..",
            "...owwwnnwwwo.oo",
            "...o1wwwwww1oo1o",
            "...o21wwww1111o.",
            "....o2111112oo..",
            "....oowo..owoo..",
            ".....oo....oo..."
        ]
    },
    {
        id: "fox",
        name: "Zorro",
        category: "Animales",
        palette: {
            "o": "#2b1208",
            "1": "#f97316",
            "2": "#ea580c",
            "w": "#fff7ed",
            "e": "#1e1b2e",
            "n": "#1e1b2e"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "................",
            "..oo........oo..",
            "..o2o......o2o..",
            "..o1wo....ow1o..",
            "..o11oooooo11o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..oww11nn11wwo..",
            "...owwwwwwwwooo.",
            "...o11wwww11o1wo",
            "...o21wwww111wwo",
            "....o2111112ooo.",
            "....oo2o..o2o...",
            ".....oo....oo..."
        ]
    },
    {
        id: "bunny",
        name: "Conejo",
        category: "Animales",
        palette: {
            "o": "#332940",
            "1": "#ffffff",
            "2": "#e2e8f0",
            "p": "#fbcfe8",
            "e": "#1e1b2e",
            "n": "#f472b6"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "....oo....oo....",
            "...o1po..op1o...",
            "...o1po..op1o...",
            "...o1po..op1o...",
            "...o11oooo11o...",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1p11nn11p1o..",
            "...o11111111o...",
            "...o21111112oo..",
            "...o2111111111o.",
            "....o2111112oo..",
            "....oo1o..o1oo..",
            ".....oo....oo..."
        ]
    },
    {
        id: "panda",
        name: "Panda",
        category: "Animales",
        palette: {
            "o": "#111827",
            "1": "#f8fafc",
            "2": "#e5e7eb",
            "k": "#1f2937",
            "e": "#ffffff",
            "p": "#fda4af"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[3, 9], [12, 9]],
        grid: [
            "................",
            "................",
            "..ooo......ooo..",
            ".okkkooooookkko.",
            ".okk11111111kko.",
            "..oo11111111oo..",
            "..o1111111111o..",
            "..o1kkk11kkk1o..",
            "..o1kek11kek1o..",
            "..o1pkkookkp1o..",
            "...o11111111o...",
            "..okkk1111kkko..",
            "..okk111111kko..",
            "...oo211112oo...",
            "....okko.okko...",
            ".....oo...oo...."
        ]
    },
    {
        id: "frog",
        name: "Rana",
        category: "Animales",
        palette: {
            "o": "#14351c",
            "1": "#4ade80",
            "2": "#22c55e",
            "w": "#dcfce7",
            "e": "#1e1b2e",
            "p": "#fda4af"
        },
        eyes: [[4, 5], [11, 5]],
        blush: [[3, 8], [12, 8]],
        grid: [
            "................",
            "................",
            "................",
            "...ooo....ooo...",
            "..o111o..o111o..",
            "..o1e1oooo1e1o..",
            "..o1111111111o..",
            ".o111111111111o.",
            ".o1p111oo111p1o.",
            ".o211111111112o.",
            "..o21wwwwww12o..",
            "..o21wwwwww12o..",
            "..o221wwww122o..",
            "...oo222222oo...",
            "..oo2o....o2oo..",
            "..ooo......ooo.."
        ]
    },
    {
        id: "penguin",
        name: "Pingüino",
        category: "Animales",
        palette: {
            "o": "#0f172a",
            "1": "#334155",
            "2": "#1e293b",
            "w": "#f8fafc",
            "b": "#fb923c",
            "e": "#0f172a",
            "p": "#fda4af"
        },
        eyes: [[5, 7], [11, 7]],
        blush: [[4, 8], [12, 8]],
        grid: [
            "................",
            "................",
            "....oooooooo....",
            "...o11111111o...",
            "..o1111111111o..",
            "..o11ww11ww11o..",
            "..o1wwwwwwww1o..",
            "..o1wewwwwwe1o..",
            "..o1wpwbbwpw1o..",
            ".o21wwwwwwww12o.",
            ".o21wwwwwwww12o.",
            ".o211wwwwww112o.",
            "..oo1wwwwww1oo..",
            "...o21111112o...",
            "...obbo..obbo...",
            "....oo....oo...."
        ]
    },
    {
        id: "owl",
        name: "Búho",
        category: "Animales",
        palette: {
            "o": "#27180c",
            "1": "#a16207",
            "2": "#78350f",
            "w": "#fef3c7",
            "b": "#f59e0b",
            "e": "#111827"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[3, 8], [12, 8]],
        grid: [
            "................",
            "................",
            "..oo........oo..",
            "..o2oo....oo2o..",
            "..o11oooooo11o..",
            "..o1111111111o..",
            "..o1www11www1o..",
            "..o1wewbbwew1o..",
            "..o1wwwbbwww1o..",
            ".o211wwwwww112o.",
            ".o211w1ww1w112o.",
            ".o211ww11ww112o.",
            "..oo1w1ww1w1oo..",
            "...o21111112o...",
            "....obboobbo....",
            ".....oo..oo....."
        ]
    },
    {
        id: "dragon",
        name: "Dragón",
        category: "Animales",
        palette: {
            "o": "#14242b",
            "1": "#34d399",
            "2": "#059669",
            "w": "#fef08a",
            "h": "#c4b5fd",
            "e": "#1e1b2e",
            "p": "#f472b6"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "................",
            "...oo......oo...",
            "...oho....oho...",
            "...o1oooooo1o...",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            ".oo1p111111p1oo.",
            "ohho11wwww11ohho",
            "oh2o21wwww12o2ho",
            ".oo.o2wwww2o.oo.",
            "....o21ww12oo1o.",
            "....o211112o1o..",
            "....oo2o.o2oo...",
            ".....oo...oo...."
        ]
    },
    {
        id: "hamster",
        name: "Hámster",
        category: "Animales",
        palette: {
            "o": "#3b2314",
            "1": "#fbbf24",
            "2": "#f59e0b",
            "w": "#fffbeb",
            "p": "#fda4af",
            "e": "#1e1b2e"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[3, 9], [12, 9]],
        grid: [
            "................",
            "................",
            "................",
            "...oo......oo...",
            "..o1poooooop1o..",
            "..o1111111111o..",
            ".o111111111111o.",
            ".o111111111111o.",
            ".o111e1ww1e111o.",
            ".o1p1wwppww1p1o.",
            ".o21wwwwwwww12o.",
            ".o21wwwwwwww12o.",
            "..o21wwwwww12o..",
            "...oo211112oo...",
            "....oopo.opoo...",
            ".....oo...oo...."
        ]
    },
    {
        id: "duck",
        name: "Patito",
        category: "Animales",
        palette: {
            "o": "#3b2706",
            "1": "#fde047",
            "2": "#eab308",
            "b": "#f97316",
            "e": "#1e1b2e",
            "p": "#fda4af"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "................",
            "......ooo.......",
            ".....o111o......",
            "....o11111o.....",
            "...o1111111o....",
            "..o111111111o...",
            "..o111111111o...",
            "..o11e1111e1o...",
            "..o1p1bbbb1po...",
            "..o111bbbb11o...",
            ".o21111111112o..",
            ".o22111111122o..",
            "..o221111122o...",
            "...oo22222oo....",
            "....obo.obo.....",
            "...obbo.obbo...."
        ]
    },
    {
        id: "bat",
        name: "Murciélago",
        category: "Animales",
        palette: {
            "o": "#0d0917",
            "1": "#4c1d95",
            "2": "#6d28d9",
            "p": "#f472b6",
            "e": "#fde047",
            "w": "#f8fafc"
        },
        eyes: [[6, 7], [9, 7]],
        blush: [[5, 8], [10, 8]],
        grid: [
            "................",
            "................",
            "....oo....oo....",
            "...o1po..op1o...",
            "...o11oooo11o...",
            "..oo11111111oo..",
            ".o2o11111111o2o.",
            "o21o11e11e11o12o",
            "o211o111111o112o",
            "o212o1w11w1o212o",
            ".o2o.o1111o.o2o.",
            "..o..o2112o..o..",
            ".....o2112o.....",
            "......oooo......",
            ".....oo..oo.....",
            "................"
        ]
    },
    {
        id: "axolotl",
        name: "Ajolote",
        category: "Animales",
        palette: {
            "o": "#4a1936",
            "1": "#fbcfe8",
            "2": "#f9a8d4",
            "g": "#f43f5e",
            "e": "#1e1b2e",
            "p": "#fb7185"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "................",
            "................",
            "..oo........oo..",
            ".oggo.oooo.oggo.",
            "..oo11111111oo..",
            ".og1111111111go.",
            "..o1111111111o..",
            ".og11e1111e11go.",
            "..o1p11oo11p1o..",
            "...o11111111o...",
            "...o21111112oo..",
            "...o2111111121o.",
            "...o2111111211o.",
            "....o211112ooo..",
            "....oo2o.o2o....",
            ".....oo...oo...."
        ]
    },
    {
        id: "witch_cat",
        name: "Gatito Bruja",
        category: "Fantasía",
        palette: {
            "o": "#0d0917",
            "h": "#6d28d9",
            "d": "#4c1d95",
            "g": "#fde047",
            "1": "#232034",
            "2": "#35314d",
            "e": "#fde047",
            "p": "#f472b6"
        },
        eyes: [[5, 9], [10, 9]],
        blush: [[4, 10], [11, 10]],
        grid: [
            ".......oo.......",
            "......ohho......",
            ".....ohhdo......",
            "....ohhhddo.....",
            "...oohggddoo....",
            ".oohhhggddhhhoo.",
            "..oo11oooo11oo..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1p11pp11p1o..",
            "...o11111111o.o.",
            "...o21111112oo1o",
            "....o211112ooo..",
            "....oo1o..o1o...",
            ".....oo....oo..."
        ]
    },
    {
        id: "knight_bug",
        name: "The Knight (Hollow Knight)",
        category: "Gaming",
        palette: {
            "o": "#0f172a",
            "1": "#f8fafc",
            "2": "#e2e8f0",
            "e": "#09080f",
            "c": "#475569",
            "d": "#334155",
            "a": "ACCENT"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "...oo......oo...",
            "..o11o....o11o..",
            "..o11o....o11o..",
            "..o111oooo111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o11e1111e11o..",
            "...o21111112o...",
            "...ooccccccoo...",
            "..ocddccccddco..",
            "..ocddcaacddco..",
            "..ocddccccddco..",
            "...oooddddooo...",
            ".....oo..oo.....",
            ".....oo..oo....."
        ]
    },
    {
        id: "slime",
        name: "Slime Mágico",
        category: "Fantasía",
        palette: {
            "o": "#1e1b2e",
            "1": "ACCENT",
            "w": "#ffffff",
            "e": "#1e1b2e",
            "p": "#fda4af"
        },
        eyes: [[5, 9], [10, 9]],
        blush: [[3, 10], [12, 10]],
        grid: [
            "................",
            "................",
            "................",
            "......oooo......",
            "....oo1111oo....",
            "...o11ww1111o...",
            "..o11w1111111o..",
            "..o1111111111o..",
            ".o111111111111o.",
            ".o111e1111e111o.",
            ".o11p111111p11o.",
            ".o11111oo11111o.",
            ".o111111111111o.",
            "..o1111111111o..",
            "...oooooooooo...",
            "................"
        ]
    },
    {
        id: "phoenix",
        name: "Fénix Bebé",
        category: "Fantasía",
        palette: {
            "o": "#3b0a0a",
            "1": "#ef4444",
            "2": "#f97316",
            "y": "#fde047",
            "w": "#fef3c7",
            "e": "#1e1b2e"
        },
        eyes: [[5, 8], [12, 8]],
        blush: [[4, 9], [13, 9]],
        grid: [
            "......oo..oo....",
            ".....oyyooyyo...",
            "....o2y2oo2y2o..",
            "....o12222221o..",
            "...o1112222111o.",
            "..o111111111111o",
            "..o111111111111o",
            "..o111111111111o",
            "..o11e11yy11e11o",
            ".oo2111yyyy1112o",
            "oy2o21wwwwww12oy",
            ".oo.o21wwww12o.o",
            "....o22111122o..",
            "....oo2o..o2oo..",
            ".....oy....yo...",
            "................"
        ]
    },
    {
        id: "ghost",
        name: "Fantasmita",
        category: "Fantasía",
        palette: {
            "o": "#312e81",
            "1": "#ffffff",
            "2": "#e0e7ff",
            "e": "#1e1b2e",
            "p": "#fda4af"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "................",
            ".....oooooo.....",
            "...oo111111oo...",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            ".o111e1111e111o.",
            ".o11p11oo11p11o.",
            ".o211111111112o.",
            "..o2111111112o..",
            "..o2111111112o..",
            "..o2112112112o..",
            "..o2oo2oo2oo2o..",
            "...o..o..o..o...",
            "................"
        ]
    },
    {
        id: "soot_sprite",
        name: "Susuwatari (Ghibli)",
        category: "Anime",
        palette: {
            "o": "#09080f",
            "1": "#18181b",
            "2": "#27272a",
            "w": "#ffffff",
            "e": "#09080f",
            "s": "ACCENT"
        },
        eyes: [[4, 8], [11, 8]],
        blush: [[3, 9], [12, 9]],
        grid: [
            "................",
            "....o..oo..o....",
            "...o1oo11oo1o...",
            "..oo11111111oo..",
            ".o111111111111o.",
            "..o1111111111o..",
            ".o11ww1111ww11o.",
            ".o1www1111www1o.",
            ".o1wew1111wew1o.",
            ".o11ww1111ww11o.",
            "..o1111111111o..",
            ".o111111111111o.",
            "..oo111ss111oo..",
            "...o1osssso1o...",
            "....o..oo..o....",
            "................"
        ]
    },
    {
        id: "kitsune",
        name: "Kitsune Blanco",
        category: "Anime",
        palette: {
            "o": "#2c1120",
            "1": "#ffffff",
            "2": "#f1f5f9",
            "r": "#f43f5e",
            "e": "#e11d48",
            "p": "#fda4af"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "..oo........oo..",
            "..oro......oro..",
            "..o1ro....or1o..",
            "..o11o....o11o..",
            "..o11oooooo11o..",
            "..o1111rr1111o..",
            "..o1111111111o..",
            "..o1r111111r1o..",
            "..o11e1111e11o..",
            "..o1p11rr11p1o..",
            "...o11111111o.oo",
            "...o211rr112oo1r",
            "...o2111111111rr",
            "....o2111112ooo.",
            "....oo2o..o2o...",
            ".....oo....oo..."
        ]
    },
    {
        id: "forest_spirit",
        name: "Totoro",
        category: "Anime",
        palette: {
            "o": "#1e293b",
            "1": "#94a3b8",
            "2": "#64748b",
            "w": "#fef3c7",
            "g": "#4ade80",
            "e": "#0f172a"
        },
        eyes: [[5, 6], [10, 6]],
        blush: [[4, 7], [11, 7]],
        grid: [
            "......oooo......",
            ".....oggggo.....",
            "...oo..oo..oo...",
            "..o11o....o11o..",
            "..o11oooooo11o..",
            "..o1111111111o..",
            "..o1we1111ew1o..",
            ".o11111oo11111o.",
            ".o111wwwwww111o.",
            ".o21w2ww2ww212o.",
            ".o21wwwwwwww12o.",
            ".o21ww2ww2ww12o.",
            "..o21wwwwww12o..",
            "...oo2wwww2oo...",
            "....oo2o.o2oo...",
            ".....oo...oo...."
        ]
    },
    {
        id: "fire_demon",
        name: "Calcifer",
        category: "Anime",
        palette: {
            "o": "#450a0a",
            "1": "#f97316",
            "2": "#ef4444",
            "y": "#fde047",
            "w": "#fef9c3",
            "e": "#18181b"
        },
        eyes: [[6, 9], [9, 9]],
        blush: [[4, 10], [11, 10]],
        grid: [
            ".......oo.......",
            "......o22o......",
            ".....o211o......",
            "....o21yy1o.oo..",
            "..ooo1yyyyo.o2o.",
            ".o2111yyyy1oo1o.",
            "..o21yyyyyy11o..",
            "..o1yywwwwyy1o..",
            "..o1ywwyywwy1o..",
            ".o21yweyyewy12o.",
            ".o21yywwwwyy12o.",
            ".o211yy22yy112o.",
            "..o211yyyy112o..",
            "...o22111122o...",
            "....oooooooo....",
            "................"
        ]
    },
    {
        id: "chainsaw_pup",
        name: "Pochita",
        category: "Anime",
        palette: {
            "o": "#3b1706",
            "1": "#fb923c",
            "2": "#ea580c",
            "m": "#cbd5e1",
            "d": "#64748b",
            "e": "#18181b",
            "w": "#fff7ed"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "......oooo......",
            ".....omddmo.....",
            "....oomddmoo....",
            ".....omddmo.....",
            "...ooo1111ooo...",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1111ww1111ooo",
            "..o1111111111omo",
            "..o2111111112ooo",
            "...o21111112o...",
            "...oo2o..o2oo...",
            "....oo....oo....",
            "................"
        ]
    },
    {
        id: "cyber_idol",
        name: "Hatsune Miku",
        category: "Anime",
        palette: {
            "o": "#0f172a",
            "1": "#2dd4bf",
            "2": "#0d9488",
            "s": "#fde6d8",
            "r": "#fb7185",
            "c": "#334155",
            "e": "#0f766e"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "....oooooooo....",
            "...o11111111o...",
            "..o1111111111o..",
            ".or1111111111ro.",
            "o12o11ssss11o21o",
            "o12osssssssso21o",
            "o12osssssssso21o",
            "o12oseessseeso2o",
            "o12ossrssrsso21o",
            "o2o.oossssoo.o2o",
            "o2o..oc11co..o2o",
            "o2o..occcco..o2o",
            ".o...occcco...o.",
            ".....o2oo2o.....",
            ".....oo..oo.....",
            "................"
        ]
    },
    {
        id: "bamboo_oni",
        name: "Nezuko",
        category: "Anime",
        palette: {
            "o": "#18181b",
            "1": "#27272a",
            "2": "#f97316",
            "s": "#fde6d8",
            "g": "#4ade80",
            "p": "#f472b6",
            "e": "#fb7185"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "....oooooooo....",
            "...o11111111o...",
            "..o11111111ppo..",
            "..o1111111111o..",
            "..o11ssssss11o..",
            "..o1ssssssss1o..",
            "..o1ssssssss1o..",
            "..o1seesssees1o.",
            "..o1sggggggs1o..",
            "..o21osssso12o..",
            "..o21oppppo12o..",
            "..o2ooppppoo2o..",
            "...oooppppooo...",
            ".....oo..oo.....",
            ".....oo..oo.....",
            "................"
        ]
    },
    {
        id: "spirit_noface",
        name: "Sin Cara (Kaonashi)",
        category: "Anime",
        palette: {
            "o": "#09080f",
            "1": "#1f202e",
            "2": "#313347",
            "w": "#f8fafc",
            "v": "#a78bfa",
            "e": "#18181b"
        },
        eyes: [[6, 6], [9, 6]],
        blush: [[5, 7], [10, 7]],
        grid: [
            ".....oooooo.....",
            "....o111111o....",
            "...o11111111o...",
            "...o1wwwwww1o...",
            "..o1wwvwwvww1o..",
            "..o1wwwwwwww1o..",
            "..o1wwewweww1o..",
            "..o1wwvwwvww1o..",
            "..o1www11www1o..",
            "..o11wwwwww11o..",
            "..o1111111111o..",
            "..o2111111112o..",
            "..o2111111112o..",
            "...o21111112o...",
            "...oo11oo11oo...",
            "....oo....oo...."
        ]
    },
    {
        id: "pink_puff",
        name: "Kirby",
        category: "Gaming",
        palette: {
            "o": "#4a1936",
            "1": "#fbcfe8",
            "2": "#f9a8d4",
            "r": "#e11d48",
            "p": "#fb7185",
            "e": "#1e3a8a"
        },
        eyes: [[6, 7], [9, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "................",
            "................",
            ".....oooooo.....",
            "...oo111111oo...",
            "..o1111111111o..",
            ".o111111111111o.",
            ".o111111111111o.",
            "o11111e11e11111o",
            "o111p1e11e1p111o",
            ".o11111oo11111o.",
            ".o211111111112o.",
            "..o2111111112o..",
            "...oo222222oo...",
            "..orrrroorrrro..",
            "..orrrroorrrro..",
            "...oooo..oooo..."
        ]
    },
    {
        id: "spark_mouse",
        name: "Pikachu",
        category: "Gaming",
        palette: {
            "o": "#2e1f05",
            "1": "#fde047",
            "2": "#eab308",
            "k": "#18181b",
            "r": "#ef4444",
            "e": "#18181b"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "..oo........oo..",
            ".okko......okko.",
            "..o1ko....ok1o..",
            "..o11o....o11o..",
            "...o1oooooo1o...",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1r11oo11r1o.o",
            "...o11111111o.o1",
            "...o21111112oo1o",
            "...o211111112oo.",
            "....o211112oo...",
            "....oo2o.o2oo...",
            ".....oo...oo...."
        ]
    },
    {
        id: "pixel_skeleton",
        name: "Sans (Undertale)",
        category: "Gaming",
        palette: {
            "o": "#0f172a",
            "1": "#f8fafc",
            "2": "#e2e8f0",
            "b": "#3b82f6",
            "d": "#1d4ed8",
            "e": "#0f172a",
            "p": "#f472b6"
        },
        eyes: [[5, 6], [10, 6]],
        blush: [[4, 7], [11, 7]],
        grid: [
            "................",
            "....oooooooo....",
            "...o11111111o...",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1111oo1111o..",
            "...o1o1o1o11o...",
            "...oobbbbbboo...",
            "..obb11bb11bbo..",
            "..obdb1bb1bdbo..",
            "..oobdbbbbdboo..",
            "....ooddddoo....",
            "....oppooppo....",
            ".....oo..oo....."
        ]
    },
    {
        id: "creeper_buddy",
        name: "Creeper (Minecraft)",
        category: "Gaming",
        palette: {
            "o": "#14351c",
            "1": "#4ade80",
            "2": "#22c55e",
            "3": "#86efac",
            "e": "#0f172a"
        },
        eyes: [[5, 5], [10, 5]],
        blush: [[4, 7], [11, 7]],
        grid: [
            "................",
            "...oooooooooo...",
            "...o11311211o...",
            "...o13111121o...",
            "...o11121111o...",
            "...o1ee11ee1o...",
            "...o1ee11ee1o...",
            "...o111ee111o...",
            "...o11eeee11o...",
            "...o21e11e12o...",
            "....oo1111oo....",
            "....o213112o....",
            "....o211122o....",
            "...oo2o..o2oo...",
            "...o22o..o22o...",
            "...oooo..oooo..."
        ]
    },
    {
        id: "blue_hog",
        name: "Sonic",
        category: "Gaming",
        palette: {
            "o": "#0f172a",
            "1": "#2563eb",
            "2": "#1d4ed8",
            "s": "#fed7aa",
            "w": "#ffffff",
            "r": "#ef4444",
            "e": "#10b981"
        },
        eyes: [[6, 6], [9, 6]],
        blush: [[5, 7], [10, 7]],
        grid: [
            "....oooooooo....",
            "..oo11111111oo..",
            ".o211111111111o.",
            "o2111111111111o.",
            ".oo11ww11ww111o.",
            "o2111ww11ww11o..",
            ".oo11we11ew11o..",
            "..o1ssssssss1o..",
            "...ooss11ssoo...",
            "...oo1ssss1oo...",
            "...o21ssss12o...",
            "....oo1oo1oo....",
            "...orrwoowrro...",
            "...orrr..rrro...",
            "....ooo..ooo....",
            "................"
        ]
    },
    {
        id: "red_mushroom",
        name: "Super Champiñón (Mario)",
        category: "Gaming",
        palette: {
            "o": "#1e1b2e",
            "1": "#ef4444",
            "2": "#dc2626",
            "w": "#ffffff",
            "s": "#fef3c7",
            "e": "#18181b"
        },
        eyes: [[6, 11], [9, 11]],
        blush: [[5, 12], [10, 12]],
        grid: [
            "................",
            "....oooooooo....",
            "..oo11wwww11oo..",
            ".o111wwwwww111o.",
            ".o111wwwwww111o.",
            "o1ww11wwww11ww1o",
            "o1ww11111111ww1o",
            "o21111111111112o",
            ".o221111111122o.",
            "..oooooooooooo..",
            "...osssssssso...",
            "...ossessesso...",
            "...osssssssso...",
            "....osssssso....",
            ".....oooooo.....",
            "................"
        ]
    },
    {
        id: "straw_berry",
        name: "Fresa Alada (Celeste)",
        category: "Gaming",
        palette: {
            "o": "#3b0a1a",
            "1": "#f43f5e",
            "2": "#e11d48",
            "g": "#4ade80",
            "w": "#ffffff",
            "y": "#fde047",
            "e": "#18181b"
        },
        eyes: [[6, 8], [9, 8]],
        blush: [[5, 9], [10, 9]],
        grid: [
            "................",
            "......oooo......",
            ".....oggggo.....",
            "....ooggggoo....",
            ".ooo11111111ooo.",
            "owwo11y11y11owwo",
            "owwo11111111owwo",
            ".oo.o111111o.oo.",
            "....o1e11e1o....",
            "....o111111o....",
            ".....o2y12o.....",
            ".....o2112o.....",
            "......o22o......",
            ".......oo.......",
            "................",
            "................"
        ]
    },
    {
        id: "chibi_wizard",
        name: "Vivi (Mago Negro)",
        category: "Fantasía",
        palette: {
            "o": "#0f172a",
            "1": "#312e81",
            "2": "#4338ca",
            "g": "#fde047",
            "c": "#1e1b2e",
            "e": "#fde047",
            "a": "ACCENT"
        },
        eyes: [[6, 8], [10, 8]],
        blush: [[5, 9], [11, 9]],
        grid: [
            ".......oo.......",
            "......o22o......",
            ".....o2g2o......",
            "....o22211o.....",
            "...o2211111o....",
            "..o211aaaa11o...",
            ".oo111111111oo..",
            "..oocccccccoo...",
            "...occeccceco...",
            "...occcccccco...",
            "...ooaaaaaaoo...",
            "..o211aaaa112o..",
            "..o2111111112o..",
            "...oo211112oo...",
            ".....oo..oo.....",
            "................"
        ]
    },
    {
        id: "unicorn",
        name: "Unicornio Bebé",
        category: "Fantasía",
        palette: {
            "o": "#3b234a",
            "1": "#ffffff",
            "2": "#f1f5f9",
            "g": "#fde047",
            "m": "#f0abfc",
            "c": "#67e8f9",
            "e": "#1e1b2e"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            ".......oo.......",
            "......oggo......",
            "...oo.oggo.oo...",
            "..o1mooooo1mo...",
            "..o11mmccmm1o...",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o1111111111o..",
            "..o11e1111e11o..",
            "..o1111mm1111o..",
            "...o11111111om..",
            "...o21111112ocm.",
            "...o21111112om..",
            "....o211112oo...",
            "....oo2o.o2oo...",
            ".....oo...oo...."
        ]
    },
    {
        id: "forest_fairy",
        name: "Hadita Luminosa",
        category: "Fantasía",
        palette: {
            "o": "#1e1b2e",
            "1": "ACCENT",
            "w": "#ffffff",
            "s": "#fde6d8",
            "g": "#fde047",
            "e": "#1e1b2e"
        },
        eyes: [[6, 7], [10, 7]],
        blush: [[5, 8], [11, 8]],
        grid: [
            "......oooo......",
            ".....oggggo.....",
            "....oo1111oo....",
            "...o11111111o...",
            ".ooo1ssssss1ooo.",
            "o1wwo1ssss1oww1o",
            "o1wwossssssoww1o",
            ".o1wosesssesw1o.",
            "..ooossssssooo..",
            ".oww.oo11oo.wwo.",
            "..oo.o1111o.oo..",
            ".....o1ww1o.....",
            "....o111111o....",
            ".....oo..oo.....",
            "................",
            "................"
        ]
    },
    {
        id: "mimic_chest",
        name: "Cofre Mímico",
        category: "Fantasía",
        palette: {
            "o": "#271408",
            "1": "#b45309",
            "2": "#78350f",
            "g": "#fbbf24",
            "w": "#ffffff",
            "r": "#fb7185",
            "e": "#fde047"
        },
        eyes: [[5, 6], [10, 6]],
        blush: [[4, 7], [11, 7]],
        grid: [
            "................",
            "................",
            "...oooooooooo...",
            "..og111gg111go..",
            ".og1111gg1111go.",
            ".og2222gg2222go.",
            ".oo11e1gg1e11oo.",
            ".oowwwwoowwwwoo.",
            ".oorrrrrrrrrroo.",
            ".oo1111gg1111oo.",
            ".og1111gg1111go.",
            ".og2111111112go.",
            "..og22222222go..",
            "...oooooooooo...",
            "....oo....oo....",
            "................"
        ]
    },
    {
        id: "baby_alien",
        name: "Grogu (Baby Yoda)",
        category: "Cine y Series",
        palette: {
            "o": "#14351c",
            "1": "#86efac",
            "2": "#4ade80",
            "p": "#fda4af",
            "c": "#d6b892",
            "d": "#a88964",
            "e": "#09080f"
        },
        eyes: [[6, 7], [9, 7]],
        blush: [[5, 8], [10, 8]],
        grid: [
            "................",
            "................",
            ".....oooooo.....",
            "....o111111o....",
            "oooo11111111oooo",
            "o1pp11111111pp1o",
            ".ooo11111111ooo.",
            "...o11e11e11o...",
            "...o21111112o...",
            "...ooccccccoo...",
            "..occddccddcco..",
            "..occcccccccco..",
            "..ocddccccddco..",
            "...ooccccccoo...",
            "....oo....oo....",
            "................"
        ]
    },
    {
        id: "blue_koala",
        name: "Stitch",
        category: "Cine y Series",
        palette: {
            "o": "#0f172a",
            "1": "#3b82f6",
            "2": "#2563eb",
            "l": "#93c5fd",
            "p": "#f472b6",
            "e": "#09080f"
        },
        eyes: [[5, 8], [10, 8]],
        blush: [[4, 9], [11, 9]],
        grid: [
            "................",
            ".ooo........ooo.",
            "o1ppo......opp1o",
            "o1ppo.oooo.opp1o",
            ".o11oo1111oo11o.",
            "..oo11111111oo..",
            "..o1111111111o..",
            "..o1ll1111ll1o..",
            "..o1le1221el1o..",
            "..o1111221111o..",
            "...o11llll11o...",
            "...o21llll12o...",
            "...o211ll112o...",
            "....o211112o....",
            "....oo2o.o2oo...",
            ".....oo...oo...."
        ]
    },
    {
        id: "mini_robot",
        name: "WALL·E",
        category: "Cine y Series",
        palette: {
            "o": "#27180c",
            "1": "#f59e0b",
            "2": "#d97706",
            "m": "#cbd5e1",
            "d": "#64748b",
            "e": "#0f172a"
        },
        eyes: [[4, 4], [11, 4]],
        blush: [[3, 5], [12, 5]],
        grid: [
            "................",
            "................",
            "..oooo....oooo..",
            ".ommmmo..ommmmo.",
            ".ommemo..omemmo.",
            ".ommmmo..ommmmo.",
            "..oooo.oo.oooo..",
            "......oddo......",
            "...oooooooooo...",
            "..od11111111do..",
            "..od11dddd11do..",
            "..od21111112do..",
            "..oo22222222oo..",
            ".oddoodddoodddo.",
            ".oddo......oddo.",
            "..oo........oo.."
        ]
    },
    {
        id: "space_crew",
        name: "Tripulante (Among Us)",
        category: "Cine y Series",
        palette: {
            "o": "#0f172a",
            "1": "ACCENT",
            "v": "#67e8f9",
            "w": "#ffffff",
            "e": "#0f172a"
        },
        eyes: [[7, 6], [10, 6]],
        blush: [[6, 7], [11, 7]],
        grid: [
            "................",
            ".....oooooo.....",
            "....o111111o....",
            "...o11111111o...",
            "...o11oooooo1o..",
            "..oo1ovwwvvvo...",
            ".o11oovevvevo...",
            ".o11oovvvvvvo...",
            ".o11o1oooooo1o..",
            ".o11o11111111o..",
            ".o11o11111111o..",
            "..ooo11111111o..",
            "....o111oo111o..",
            "....o11o..o11o..",
            "....ooo....ooo..",
            "................"
        ]
    },
    {
        id: "tooth_dragon",
        name: "Chimuelo (Toothless)",
        category: "Cine y Series",
        palette: {
            "o": "#05050a",
            "1": "#18181b",
            "2": "#27272a",
            "e": "#4ade80",
            "r": "#ef4444"
        },
        eyes: [[5, 7], [10, 7]],
        blush: [[4, 8], [11, 8]],
        grid: [
            "................",
            "..oo........oo..",
            "..o2o......o2o..",
            ".oo1oooooooo1oo.",
            "o21111111111112o",
            ".oo1111111111oo.",
            "..o1111111111o..",
            "..o11e1111e11o..",
            ".oo1111111111oo.",
            "o22o11111111o22o",
            "o21o21111112o12o",
            ".oo.o211112o.oo.",
            "....o211112ooro.",
            "....o211112oro..",
            "....oo1o.o1oo...",
            ".....oo...oo...."
        ]
    },
    {
        id: "marshmallow_bot",
        name: "Baymax",
        category: "Cine y Series",
        palette: {
            "o": "#334155",
            "1": "#ffffff",
            "2": "#e2e8f0",
            "e": "#0f172a"
        },
        eyes: [[5, 5], [10, 5]],
        blush: [[4, 6], [11, 6]],
        grid: [
            "................",
            ".....oooooo.....",
            "....o111111o....",
            "...o11111111o...",
            "...o11111111o...",
            "...o1eooooe1o...",
            "....o111111o....",
            "...oo111111oo...",
            "..o1111111111o..",
            ".o111111111111o.",
            ".o111111111111o.",
            ".o211111111112o.",
            "..o2111111112o..",
            "...oo22oo22oo...",
            "....oo....oo....",
            "................"
        ]
    }
]

function getPetById(petId) {
    for (var i = 0; i < PET_CATALOG.length; i++) {
        if (PET_CATALOG[i].id === petId) {
            return PET_CATALOG[i]
        }
    }
    return PET_CATALOG[0]
}

function listCategories() {
    var seen = {}
    var result = [{ label: "Todas las categorías", value: "all" }]
    for (var i = 0; i < PET_CATALOG.length; i++) {
        var cat = PET_CATALOG[i].category || "Otros"
        if (!seen[cat]) {
            seen[cat] = true
            result.push({ label: cat, value: cat })
        }
    }
    return result
}

function listPetOptions(categoryFilter) {
    var filter = categoryFilter || "all"
    var result = []
    if (filter === "all") {
        result.push({ label: "☁️ Kumo (Nube nativa)", value: "kumo", category: "Original" })
    }
    for (var i = 0; i < PET_CATALOG.length; i++) {
        var p = PET_CATALOG[i]
        if (filter !== "all" && p.category !== filter) continue
        var icon = "🐾"
        if (p.category === "Anime") icon = "✨"
        else if (p.category === "Fantasía") icon = "🔮"
        else if (p.category === "Gaming") icon = "🎮"
        else if (p.category === "Cine y Series") icon = "🎬"
        result.push({
            label: icon + " " + p.name + " (" + p.category + " · Pixel Art)",
            value: p.id,
            category: p.category
        })
    }
    if (filter === "all") {
        result.push({
            label: "🖼️ Imagen o GIF personalizado",
            value: "custom",
            category: "Personalizado"
        })
    }
    return result
}
