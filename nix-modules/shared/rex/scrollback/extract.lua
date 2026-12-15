local M = {}

local title_max = 40

local function percent_decode(text)
  return (text:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

-- Characters that make displayed text differ from what opens: controls,
-- zero-width marks, line separators, bidi overrides and isolates.
local invisible = {
  "%c",
  "\194\173",              -- U+00AD
  "\226\128[\139-\143]",   -- U+200B..U+200F
  "\226\128[\168-\174]",   -- U+2028..U+202E
  "\226\129[\160-\175]",   -- U+2060..U+206F
  "\239\187\191",          -- U+FEFF
}

local function clean(text)
  for _, pattern in ipairs(invisible) do text = text:gsub(pattern, "") end
  return text
end

local function drop_tracking(query)
  local kept = {}
  for param in query:gmatch("[^&]+") do
    if not param:find("^utm_") then kept[#kept + 1] = param end
  end
  return #kept > 0 and "?" .. table.concat(kept, "&") or ""
end

-- The end of a URL tells similar links apart, and the picker clips rows at the
-- end, so the title keeps whole path segments from the end. Cutting at "/"
-- never invents a path or splits a character. A last segment longer than the
-- limit stays whole and the picker clips it.
local function path_tail(path, suffix, max)
  local segments = {}
  for segment in path:gmatch("[^/]+") do segments[#segments + 1] = segment end
  local title = (segments[#segments] or "") .. suffix
  for i = #segments - 1, 1, -1 do
    local candidate = segments[i] .. "/" .. title
    if #candidate > max - 2 then return "…/" .. title end
    title = candidate
  end
  return title
end

-- Approximates the registrable domain without the public suffix list: two
-- labels, or three under a two-letter TLD with a short second level (co.uk,
-- com.br). Showing a label too many is safe; one too few would not be.
local function site(host)
  local name = host:gsub(":%d+$", "")
  if name:find("^%[") or name:find("^[%d.]+$") then return name end
  local labels = {}
  for label in name:gmatch("[^.]+") do labels[#labels + 1] = label end
  local keep = 2
  if #labels >= 3 and #labels[#labels] == 2 and #labels[#labels - 1] <= 3 then keep = 3 end
  if #labels <= keep then return name end
  return table.concat(labels, ".", #labels - keep + 1)
end

-- A rex.ui.pick item for a URL from M.urls. The id is the URL that opens; the
-- other fields only display it. The title leads with the distinctive end, the
-- subtitle starts with the host so clipping never hides it, and the detail
-- keeps the site on screen. The picker filters on all three.
function M.url_item(url, home)
  local scheme, rest = url:match("^(%a[%w+.-]*)://(.*)$")
  scheme = scheme:lower()
  local authority, path, query, fragment = rest:match("^([^/?#]*)([^?#]*)(%??[^#]*)(#?.*)$")

  if scheme == "file" and (authority == "" or authority:lower() == "localhost") then
    local file = clean(percent_decode(path)):gsub("(.)/+$", "%1")
    if home and (file == home or file:sub(1, #home + 1) == home .. "/") then
      file = "~" .. file:sub(#home + 1)
    end
    local dir, name = file:match("^(.*)/([^/]+)$")
    if not dir then return { id = url, title = file, icon = "document" } end
    return { id = url, title = name, subtitle = dir == "" and "/" or dir, icon = "document" }
  end

  -- The host follows any userinfo, so "github.com@evil.example" shows evil.example.
  local host = authority:match("[^@]*$"):lower()
  if (scheme == "https" and host:find(":443$")) or (scheme == "http" and host:find(":80$")) then
    host = host:gsub(":%d+$", "")
  end
  host = clean(host:gsub("^www%.", ""))
  local icon = scheme == "https" and "link" or "globe"

  path = clean(path)
  if fragment == "#" then fragment = "" end
  local suffix = clean((query == "" and "" or drop_tracking(query:sub(2))) .. fragment)
  local title = path_tail(path, suffix, title_max)
  if title == "" then return { id = url, title = host, icon = icon } end
  return { id = url, title = title, subtitle = host .. path .. suffix, detail = site(host), icon = icon }
end

function M.urls(text, limit)
  local matches = {}
  local function add(pos, url)
    matches[#matches + 1] = { pos = pos, url = url }
  end

  local middle = "[-A-Za-z0-9+&@#/%%?=~_|!:,.;]"
  local last = "[-A-Za-z0-9+&@#/%%=~_|]"
  for _, scheme in ipairs({ "https?", "ftp", "file" }) do
    for pos, url in text:gmatch("()(" .. scheme .. ":///?" .. middle .. "*" .. last .. ")") do
      add(pos, url)
    end
  end

  local function add_http(pos, after)
    local _, path_end = text:find("^/[^%s'\"`<>]*", after)
    add(pos, "http://" .. text:sub(pos, path_end or after - 1))
  end
  for pos, label, after in text:gmatch("()%f[%w_]www%.([A-Za-z][A-Za-z0-9%-]+)%.[A-Za-z][A-Za-z]+()") do
    if label:sub(-1) ~= "-" and not label:find("--", 1, true) then
      add_http(pos, after)
    end
  end
  local octet = "%d%d?%d?"
  local ipv4 = table.concat({ octet, octet, octet, octet }, "%.")
  for pos, after in text:gmatch("()%f[%w_]" .. ipv4 .. "()") do
    local _, port_end = text:find("^:%d%d?%d?%d?%d?", after)
    add_http(pos, port_end and port_end + 1 or after)
  end

  for pos, host, repo in text:gmatch("()git@([^%s:'\"`<>/]+)[:/]([^%s'\"`<>]+)") do
    if pos > 6 and text:sub(pos - 6, pos - 1) == "ssh://" then pos = pos - 6 end
    add(pos, "https://" .. host .. "/" .. repo)
  end
  for pos, repo in text:gmatch("()['\"]([_A-Za-z0-9%-]+/[_.A-Za-z0-9%-]+)['\"]") do
    add(pos, "https://github.com/" .. repo)
  end

  table.sort(matches, function(a, b)
    if a.pos == b.pos then return a.url > b.url end
    return a.pos > b.pos
  end)
  local items, seen = {}, {}
  for _, match in ipairs(matches) do
    if not seen[match.url] then
      seen[match.url] = true
      items[#items + 1] = match.url
      if #items == limit then break end
    end
  end
  return items
end

function M.absolute_path(path)
  -- Lexical normalization, not realpath: symlinks are not followed here.
  local parts = {}
  for part in path:gmatch("[^/]+") do
    if part == ".." then
      parts[#parts] = nil
    elseif part ~= "." then
      parts[#parts + 1] = part
    end
  end
  local root = path:sub(1, 2) == "//" and path:sub(3, 3) ~= "/" and "//" or "/"
  return root .. table.concat(parts, "/")
end

function M.file_candidates(text, cwd, home)
  local by_path = {}
  for pos, token in text:gmatch("()([^%s`'\"<>()%[%]{}]+)") do
    local path = token:gsub("[.,;:]+$", "")
    if path:sub(1, 7) == "file://" then
      local authority, uri_path = path:match("^file://([^/?#]*)([^?#]*)")
      path = nil
      if authority == "" or authority == "localhost" then
        path = percent_decode(uri_path)
      end
    elseif path:find(":", 1, true) or not path:find("[/%.]") then
      path = nil
    end
    if path and path ~= "" and not path:find("%c") then
      if home and path:sub(1, 2) == "~/" then path = home .. path:sub(2) end
      local absolute = path:sub(1, 1) == "/" and path or cwd .. "/" .. path
      by_path[absolute] = { path = absolute, title = path, pos = pos }
    end
  end
  local items = {}
  for _, item in pairs(by_path) do items[#items + 1] = item end
  table.sort(items, function(a, b) return a.pos > b.pos end)
  return items
end

return M
