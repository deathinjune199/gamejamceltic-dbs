local Inventory = require("inventory")

local ObjectsType = Inventory.ObjectsType

---@type Object[]
local Items = {
    {
        id = "grease",
        type = ObjectsType.OBJECT,
        name = "Graisse",
        description = "Un morceau de graisse animale. De quoi raviver la flamme de la torche.",
        image = "assets/graisse.png",
        usable = true,
        stackable = true,
    },
}

return Items
