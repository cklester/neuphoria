// The search and the choice of light or dark. The pages can be read without it.
(() => {
  const root = document.currentScript.dataset.root
  const html = document.documentElement

  const theme = document.querySelector(".theme")
  const isDark = () => (html.dataset.theme || (matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light")) === "dark"
  const label = () => { theme.textContent = isDark() ? "Light" : "Dark" }
  theme.hidden = false
  label()
  theme.onclick = () => {
    html.dataset.theme = isDark() ? "light" : "dark"
    try { localStorage.setItem("neuphoria-theme", html.dataset.theme) } catch (e) {}
    label()
  }

  document.querySelector("nav [aria-current]")?.scrollIntoView({ block: "nearest" })

  const form = document.querySelector("form")
  const input = form.querySelector("input")
  const results = document.getElementById("results")
  form.hidden = false

  let loading
  const load = () => loading ||= new Promise((done, failed) => {
    const script = document.createElement("script")
    script.src = root + "search.js"
    script.onload = done
    script.onerror = failed
    document.head.append(script)
  })

  // 0 is the best, and 9 is not found
  const rank = (name, words) => {
    const text = name.toLowerCase(), all = words.join(" ")
    if (text === all) return 0
    if (text.startsWith(all)) return 1
    if (!words.every(w => text.includes(w))) return 9
    return new RegExp("(^|[^a-z0-9])" + words[0].replace(/[^a-z0-9]/g, "\\$&")).test(text) ? 2 : 3
  }

  const show = async () => {
    const words = input.value.toLowerCase().split(/\s+/).filter(Boolean)
    if (!words.length) { results.hidden = true; return }
    try { await load() } catch (e) { loading = null; return }
    const { pages, found } = window.manual
    const list = found
      .map(([name, page, anchor]) => ({ name, page, anchor, rank: rank(name, words) }))
      .filter(x => x.rank < 9)
      .sort((a, b) => a.rank - b.rank || a.name.length - b.name.length || a.page - b.page)
      .slice(0, 30)
    results.replaceChildren(...list.map(x => {
      const line = document.createElement("li"), link = document.createElement("a"), where = document.createElement("span")
      link.href = root + pages[x.page][1] + (x.anchor && "#" + x.anchor)
      link.textContent = x.name
      if (x.anchor) where.textContent = pages[x.page][0]
      link.append(where)
      line.append(link)
      return line
    }))
    if (!list.length) {
      const none = document.createElement("p")
      none.textContent = "Nothing has that name. Try a part of it, such as “sort”."
      const line = document.createElement("li")
      line.append(none)
      results.append(line)
    }
    results.hidden = false
  }

  input.onfocus = () => { load().catch(() => { loading = null }); show() }
  input.oninput = show
  form.onsubmit = event => { event.preventDefault(); results.querySelector("a")?.click() }
  form.onkeydown = event => {
    const links = [...results.querySelectorAll("a")], at = links.indexOf(document.activeElement)
    if (event.key === "Escape") { results.hidden = true; input.blur() }
    else if (event.key === "ArrowDown" && links.length) { event.preventDefault(); links[Math.min(at + 1, links.length - 1)].focus() }
    else if (event.key === "ArrowUp" && at >= 0) { event.preventDefault(); (links[at - 1] || input).focus() }
  }
  results.onclick = () => { results.hidden = true }
  addEventListener("click", event => { if (!form.contains(event.target)) results.hidden = true })
  addEventListener("keydown", event => {
    if (event.key === "/" && !/^(INPUT|TEXTAREA)$/.test(document.activeElement.tagName)) { event.preventDefault(); input.focus() }
  })
})()
