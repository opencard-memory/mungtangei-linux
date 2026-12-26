/* 뭉탱이 리눅스 APT 저장소 — 상태 표시, 패키지 목록, 복사 버튼 (외부 의존성 없음) */
(function () {
  "use strict";

  function fmtDate(utcString) {
    if (!utcString) return "—";
    var d = new Date(utcString);
    if (isNaN(d.getTime())) return utcString;
    try {
      return new Intl.DateTimeFormat("ko-KR", {
        timeZone: "Asia/Seoul",
        year: "numeric", month: "2-digit", day: "2-digit",
        hour: "2-digit", minute: "2-digit", hour12: false
      }).format(d) + " KST";
    } catch (e) {
      return d.toISOString().replace("T", " ").slice(0, 16) + " UTC";
    }
  }

  function parseRelease(text) {
    var fields = {};
    text.replace(/\r/g, "").split("\n").forEach(function (line) {
      if (!line) return;
      if (line[0] === " " || line[0] === "\t") return;
      var i = line.indexOf(":");
      if (i > 0) fields[line.slice(0, i).trim()] = line.slice(i + 1).trim();
    });
    return fields;
  }

  function parsePackages(text) {
    var out = [];
    text.replace(/\r/g, "").split("\n\n").forEach(function (block) {
      if (!block.trim()) return;
      var stanza = {}, key = null;
      block.split("\n").forEach(function (line) {
        if ((line[0] === " " || line[0] === "\t") && key) {
          stanza[key] += "\n" + line.trim();
        } else {
          var i = line.indexOf(":");
          if (i > 0) {
            key = line.slice(0, i).trim();
            stanza[key] = line.slice(i + 1).trim();
          }
        }
      });
      if (stanza.Package) out.push(stanza);
    });
    return out;
  }

  function esc(s) {
    return String(s == null ? "" : s)
      .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function sizeLabel(kb) {
    var n = parseInt(kb, 10);
    if (!n || isNaN(n)) return "";
    if (n >= 1024) return (n / 1024).toFixed(1) + " MB";
    return n + " KB";
  }

  function setStatus(ok, text, sub) {
    var dot = document.getElementById("status-dot");
    var t = document.getElementById("status-text");
    var s = document.getElementById("status-sub");
    if (dot) dot.className = "pulse " + (ok ? "ok" : "err");
    if (t) t.textContent = text;
    if (s) s.textContent = sub || "";
  }

  function renderPackages(packages) {
    var grid = document.getElementById("pkg-grid");
    if (!grid || !packages.length) return;
    packages.sort(function (a, b) {
      var pa = parseInt(a.Priority === "required" ? "0" : "1", 10);
      var pb = parseInt(b.Priority === "required" ? "0" : "1", 10);
      if (pa !== pb) return pa - pb;
      return a.Package.localeCompare(b.Package);
    });
    grid.innerHTML = packages.map(function (p) {
      var desc = (p.Description || "").split("\n").map(esc).join("<br>");
      var meta = [];
      if (p.Architecture) meta.push("arch: " + esc(p.Architecture));
      if (p["Installed-Size"]) meta.push("설치 크기: " + esc(sizeLabel(p["Installed-Size"])));
      if (p.Section) meta.push("section: " + esc(p.Section));
      if (p.Filename) meta.push('<a href="/' + esc(p.Filename) + '">' + esc(p.Filename.split("/").pop()) + ' ↓</a>');
      return '<article class="pkg">' +
        '<header><h3>' + esc(p.Package) + '</h3><span class="ver">' + esc(p.Version || "") + '</span></header>' +
        '<p>' + desc + '</p>' +
        '<div class="meta">' + meta.map(function (m) { return "<span>" + m + "</span>"; }).join("") + '</div>' +
        '</article>';
    }).join("");
  }

  function loadRepo() {
    if (!window.fetch) {
      setStatus(false, "이 브라우저는 실시간 상태 표시를 지원하지 않습니다", "");
      return;
    }
    Promise.all([
      fetch("dists/stable/Release", { cache: "no-store" }),
      fetch("dists/stable/main/binary-amd64/Packages", { cache: "no-store" })
    ]).then(function (res) {
      if (!res[0].ok) throw new Error("Release HTTP " + res[0].status);
      if (!res[1].ok) throw new Error("Packages HTTP " + res[1].status);
      return Promise.all([res[0].text(), res[1].text()]);
    }).then(function (texts) {
      var rel = parseRelease(texts[0]);
      var pkgs = parsePackages(texts[1]);
      var el;
      if ((el = document.getElementById("st-suite"))) {
        el.textContent = (rel.Suite || "stable") + (rel.Codename ? " / " + rel.Codename : "");
      }
      if ((el = document.getElementById("st-arch"))) {
        el.textContent = (rel.Components || "main") + " / " + (rel.Architectures || "amd64");
      }
      if ((el = document.getElementById("st-date"))) el.textContent = fmtDate(rel.Date);
      if ((el = document.getElementById("st-count"))) el.textContent = pkgs.length + "개";
      setStatus(true, "저장소 정상 · Release / Packages 응답 OK",
        "stable · " + pkgs.length + "개 패키지 · " + fmtDate(rel.Date));
      renderPackages(pkgs);
    }).catch(function (err) {
      setStatus(false, "저장소 상태를 불러오지 못했습니다", String(err && err.message || err));
    });
  }

  function copyText(text, btn) {
    function done(ok) {
      var old = btn.textContent;
      btn.textContent = ok ? "복사됨! 정품 맞아~" : "복사 실패";
      setTimeout(function () { btn.textContent = old; }, 1800);
    }
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(function () { done(true); }, function () { done(false); });
      return;
    }
    var ta = document.createElement("textarea");
    ta.value = text;
    ta.style.position = "fixed";
    ta.style.opacity = "0";
    document.body.appendChild(ta);
    ta.select();
    var ok = false;
    try { ok = document.execCommand("copy"); } catch (e) { ok = false; }
    document.body.removeChild(ta);
    done(ok);
  }

  document.addEventListener("click", function (ev) {
    var btn = ev.target.closest ? ev.target.closest("button.copy") : null;
    if (!btn) return;
    copyText(btn.getAttribute("data-copy") || "", btn);
  });

  function startGlyphCycle() {
    var glyphs = document.querySelectorAll(".logo, .glyph");
    if (!glyphs.length) return;
    var letters = ["ㅁ", "ㅌ", "ㅇ"];
    var i = 0;
    function showGlyph() {
      for (var j = 0; j < glyphs.length; j++) glyphs[j].textContent = letters[i];
    }
    showGlyph();
    if (window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    window.setInterval(function () {
      i = (i + 1) % letters.length;
      showGlyph();
    }, 1000);
  }

  function init() {
    startGlyphCycle();
    loadRepo();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
