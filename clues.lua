local Inventory = require("inventory")

local ObjectsType = Inventory.ObjectsType

---@type Object[]
local Clues = {
    {
        id = "drakah_spear",
        type = ObjectsType.OBJECT,
        name = "Lance de Drakah",
        description = "La lance de Drakah. La finition reflète un grand talent pour le travail du bois, "
            .. "la pointe est en bois de renne et est attachée à l'aide de brai de bouleau. "
            .. "La hampe est cassée, on dirait qu'il s'est battu…",
        image = "assets/lance.png",
    },
    {
        id = "marked_stone",
        type = ObjectsType.PAINTING,
        name = "Grosse pierre irremarquable",
        description = "Une grosse pierre irremarquable si ce n'est pour la flèche fraîchement tracée "
            .. "au charbon de bois qui figure dessus.",
        image = "assets/grosse_pierre.png",
    },
    {
        id = "claw_marks",
        type = ObjectsType.TRACE,
        name = "Traces de griffes sur le sol",
        description = "Des traces de griffes sur le sol ainsi que des bouts de pelage "
            .. "provenant vraisemblablement d'un ours.",
        image = "assets/griffes.png",
    },
    {
        id = "bloody_knife",
        type = ObjectsType.OBJECT,
        name = "Un coutelas ensanglanté",
        description = "Un coutelas en os, le sang est encore frais, impossible de savoir "
            .. "si c'est celui de son propriétaire ou d'un agresseur éventuel, "
            .. "la finition est grossière, la lame mal entretenue.",
        image = "assets/coutelas.png",
    },
    {
        id = "blood_stain",
        type = ObjectsType.TRACE,
        name = "Une tache de sang",
        description = "Une tache de sang sur la pierre froide de la grotte, poisseux, "
            .. "la couleur encore claire indique qu'il est frais.",
        image = "assets/sang.png",
    },
    {
        id = "torn_necklace",
        type = ObjectsType.OBJECT,
        name = "Collier arraché",
        description = "Un collier de dents cassé, certaines semblent être des canines de prédateurs, "
            .. "d'autres plus petites font penser à celles d'humains.",
        image = "assets/collier.png",
    },
    {
        id = "severed_finger",
        type = ObjectsType.OBJECT,
        name = "Doigt sectionné",
        description = "Un doigt sectionné, le pouce, probablement, ou un index bien dodu, "
            .. "vous vous léchez les babines, non … continuons... "
            .. "Bizarre d'ailleurs qu'il soit coupé aussi net.",
        image = "assets/doigt.png",
    },
    {
        id = "bear_tracks",
        type = ObjectsType.TRACE,
        name = "Traces de pas d'ours",
        description = "Des traces de pas d'ours, de toute évidence adulte, "
            .. "c'est probablement l'hôte de cette caverne, "
            .. "elles ont néanmoins l'air assez anciennes.",
        image = "assets/pas_ours.png",
    },
    {
        id = "bloody_handprint",
        type = ObjectsType.TRACE,
        name = "Une empreinte de main ensanglantée",
        description = "Une empreinte de main ensanglantée sur le mur, elle semble … incomplète ?",
        image = "assets/main.png",
    },
    {
        id = "goat_horn",
        type = ObjectsType.OBJECT,
        name = "Corne de chèvre",
        description = "Une corne de chèvre traditionnelle de la tribu, son bruit inimitable garantit "
            .. "que l'on ne tombe pas sur quelqu'un de mal intentionné.",
        image = "assets/corne.png",
        usable = true,
    },
}

return Clues
