local extract = require("extract")

local function equal(actual, expected)
  assert(#actual == #expected, table.concat(actual, "\n"))
  for i, value in ipairs(expected) do assert(actual[i] == value, actual[i] .. " ~= " .. value) end
end

equal(extract.urls("See (https://example.com/path?q=1&x=2)."), {
  "https://example.com/path?q=1&x=2",
})
equal(extract.urls([[www.example.com 10.0.0.1:8080/api git@github.com:owner/repo.git 'owner/repo']]), {
  "https://github.com/owner/repo",
  "https://github.com/owner/repo.git",
  "http://10.0.0.1:8080/api",
  "http://www.example.com",
})
equal(extract.urls("no links here"), {})
equal(extract.urls("https://one.example https://two.example https://one.example", 1), {
  "https://one.example",
})
equal(extract.urls("https://example.com/?x=1&y=2;whoami"), {
  "https://example.com/?x=1&y=2;whoami",
})
equal(extract.urls("ftp://example.com file:///tmp/demo ssh://git@host.example/owner/repo"), {
  "https://host.example/owner/repo", "file:///tmp/demo", "ftp://example.com",
})

local function item(url, expected, home)
  local actual = extract.url_item(url, home)
  expected.id = url
  for _, key in ipairs({ "id", "title", "subtitle", "detail", "icon" }) do
    assert(actual[key] == expected[key],
      url .. " " .. key .. ": " .. tostring(actual[key]) .. " ~= " .. tostring(expected[key]))
  end
end

-- Whole segments from the end; the host stays in front of the subtitle.
item("https://github.com/mari-nara/accounting/pull/3368/files#diff-abc123", {
  title = "…/accounting/pull/3368/files#diff-abc123",
  subtitle = "github.com/mari-nara/accounting/pull/3368/files#diff-abc123",
  detail = "github.com", icon = "link",
})
item("https://github.com/mari-nara/accounting/pull/3368", {
  title = "mari-nara/accounting/pull/3368",
  subtitle = "github.com/mari-nara/accounting/pull/3368", detail = "github.com", icon = "link",
})
-- No path: the host alone.
item("https://www.example.com/", { title = "example.com", icon = "link" })
-- The query tells /search pages apart; tracking parameters are noise.
item("https://example.com/search?q=foo&utm_source=x#top", {
  title = "search?q=foo#top", subtitle = "example.com/search?q=foo#top",
  detail = "example.com", icon = "link",
})
-- Lookalikes show the real host; plain http and default ports are marked/dropped.
item("https://github.com@evil.example/org/repo", {
  title = "org/repo", subtitle = "evil.example/org/repo", detail = "evil.example", icon = "link",
})
item("https://github.com.evil.io/org/repo", {
  title = "org/repo", subtitle = "github.com.evil.io/org/repo", detail = "evil.io", icon = "link",
})
item("http://news.bbc.co.uk:80/a", {
  title = "a", subtitle = "news.bbc.co.uk/a", detail = "bbc.co.uk", icon = "globe",
})
-- A bidi override cannot reverse what the row shows.
item("http://example.com/\226\128\174gpj.exe", {
  title = "gpj.exe", subtitle = "example.com/gpj.exe", detail = "example.com", icon = "globe",
})
-- file:// is a path: name first, directory under ~.
item("file:///home/me/My%20Notes/todo.md", {
  title = "todo.md", subtitle = "~/My Notes", icon = "document",
}, "/home/me")
item("file:///tmp", { title = "tmp", subtitle = "/", icon = "document" })

local paths = {}
for i, item in ipairs(extract.file_candidates([[
README.md file://remote/tmp/no file:///tmp/reject%0Athis ~/project/notes.md
file://localhost/tmp/two%20words.txt?download=yes ./docs/../README.md
]], "/work", "/home/me")) do
  paths[i] = extract.absolute_path(item.path)
end
equal(paths, { "/work/README.md", "/tmp/two words.txt", "/home/me/project/notes.md", "/work/README.md" })
