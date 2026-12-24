--!nonstrict
-- As teclas para abrir um webapp: quais estão livres e quais combinam com o
-- nome. A convenção é a do hypr/hyprland/keybinds.lua: SUPER+SHIFT+letra abre
-- um app; SUPER+SHIFT+ALT+letra, uma variante ou um app vizinho.

local M = {}

M.LAYERS = { "SUPER+SHIFT", "SUPER+ALT+SHIFT" }
M.ROWS = { "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM" }

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
-- a um SHIFT do SUPER+Q e do SUPER+W, que fecham a janela: dá para escolher,
-- mas não são sugeridas
local RISKY = { ["SUPER+SHIFT+Q"] = true, ["SUPER+SHIFT+W"] = true }
local SUGGESTIONS = 3

-- Letras com acento mais comuns, para "Área" sugerir o A
local PLAIN = {
  ["á"] = "a",
  ["à"] = "a",
  ["â"] = "a",
  ["ã"] = "a",
  ["ä"] = "a",
  ["Á"] = "a",
  ["À"] = "a",
  ["Â"] = "a",
  ["Ã"] = "a",
  ["é"] = "e",
  ["ê"] = "e",
  ["è"] = "e",
  ["É"] = "e",
  ["Ê"] = "e",
  ["í"] = "i",
  ["Í"] = "i",
  ["ó"] = "o",
  ["ô"] = "o",
  ["õ"] = "o",
  ["ö"] = "o",
  ["Ó"] = "o",
  ["Ô"] = "o",
  ["Õ"] = "o",
  ["ú"] = "u",
  ["ü"] = "u",
  ["Ú"] = "u",
  ["Ü"] = "u",
  ["ç"] = "c",
  ["Ç"] = "c",
  ["ñ"] = "n",
  ["Ñ"] = "n",
}

-- Saída do webapp-bind --list ("teclas<TAB>descrição<TAB>classe") →
-- { teclas → descrição } e, só dos webapps, { classe → { layer, letter, name } }
-- e { classe → teclas }, também dos escritos à mão fora da convenção
function M.parse(stdout)
  local taken, webapps, keysOf = {}, {}, {}
  for line in stdout:gmatch("[^\n]+") do
    local keys, desc, class = line:match("^([^\t]+)\t([^\t]*)\t(.*)$")
    if keys then
      taken[keys] = desc
      local layer, letter = keys:match("^(.*)%+(%a)$")
      if class ~= "" then
        keysOf[class] = keys
      end
      if class ~= "" and table.find(M.LAYERS, layer) then
        webapps[class] = { layer = layer, letter = letter, name = desc:match("^Apps: (.+) %(web app%)$") }
      end
    end
  end
  return taken, webapps, keysOf
end

-- A classe da janela de uma URL: a mesma conta do webapp-install (window_class)
function M.windowClass(url)
  local address = url:gsub("^%a[%w+.-]*://", ""):gsub("[?#].*$", "")
  local host, path = address:match("^([^/]*)(.*)$")
  host = host:gsub("^.*@", ""):gsub(":%d*$", ""):lower()
  path = (if path == "" then "/" else path):gsub("/", "_")
  return `chrome-{host}_{path}-Default`
end

-- As letras do nome, da mais lembrável para a menos: a inicial de cada palavra
-- (e maiúscula no meio, o T do YouTube), depois as outras na ordem
local function letters(name)
  local plain = name:gsub("[\xC2-\xF4][\x80-\xBF]+", PLAIN)
  local out, seen = {}, {}
  local function add(letter)
    letter = letter:upper()
    if not seen[letter] then
      seen[letter] = true
      table.insert(out, letter)
    end
  end
  for word in plain:gmatch("%a+") do
    add(word:sub(1, 1))
  end
  for letter in plain:gmatch("%l(%u)") do
    add(letter)
  end
  for letter in plain:gmatch("%a") do
    add(letter)
  end
  return out
end

-- Até três teclas livres de uma camada: primeiro as do nome, depois o alfabeto
function M.suggest(name, layer, taken)
  local out, seen = {}, {}
  local function consider(letter)
    local keys = `{layer}+{letter}`
    if #out < SUGGESTIONS and not seen[letter] and taken[keys] == nil and not RISKY[keys] then
      seen[letter] = true
      table.insert(out, letter)
    end
  end
  for _, letter in ipairs(letters(name)) do
    consider(letter)
  end
  for letter in ALPHABET:gmatch("%a") do
    consider(letter)
  end
  return out
end

-- A melhor tecla para o nome: a inicial, com SHIFT ou com SHIFT+ALT; senão
-- outra letra do nome; senão a primeira livre. nil com tudo ocupado
function M.best(name, taken)
  local initial = letters(name)[1]
  for _, layer in ipairs(M.LAYERS) do
    if initial and M.suggest(name, layer, taken)[1] == initial then
      return layer, initial
    end
  end
  for _, layer in ipairs(M.LAYERS) do
    local first = M.suggest(name, layer, taken)[1]
    if first then
      return layer, first
    end
  end
  return nil, nil
end

-- "SUPER+ALT+SHIFT", "C" → "SUPER + SHIFT + ALT + C", como no keybinds.lua
function M.spec(layer, letter)
  return if layer == M.LAYERS[2] then `SUPER + SHIFT + ALT + {letter}` else `SUPER + SHIFT + {letter}`
end

return M
