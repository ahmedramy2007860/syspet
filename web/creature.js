// Hanata (حناطة), the SysPet guardian, drawn as inline SVG.
// One line per mood in FACES: each team member edits their own mood(s) and credits themselves in README.md.
(function () {
  try {
    // The body is the same for every mood. Only the face changes.
    const BODY = '<defs><linearGradient id="crS" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1b8a9a"/><stop offset="1" stop-color="#083a47"/></linearGradient></defs>' +
      '<ellipse cx="100" cy="190" rx="54" ry="7" fill="#000" opacity=".35"/>' +
      '<g stroke="#e8b84b" stroke-width="6" stroke-linecap="round" fill="none"><path d="M46 120L22 108M44 142L18 148M56 164L32 182M154 120L178 108M156 142L182 148M144 164L168 182"/></g>' +
      '<ellipse cx="100" cy="134" rx="58" ry="52" fill="url(#crS)" stroke="#e8b84b" stroke-width="4"/>' +
      '<path d="M100 90V186" stroke="#e8b84b" stroke-width="3"/>' +
      '<g fill="#e8b84b"><circle cx="76" cy="146" r="4"/><circle cx="124" cy="146" r="4"/><circle cx="68" cy="166" r="3.5"/><circle cx="132" cy="166" r="3.5"/><circle cx="84" cy="176" r="3"/><circle cx="116" cy="176" r="3"/></g>' +
      '<circle cx="100" cy="80" r="38" fill="#19a3b4" stroke="#e8b84b" stroke-width="4"/>' +
      '<path d="M62 116Q100 146 138 116" fill="none" stroke="#e8b84b" stroke-width="6" stroke-linecap="round"/>' +
      '<g fill="#e8b84b"><circle cx="78" cy="126" r="3"/><circle cx="100" cy="131" r="3.5"/><circle cx="122" cy="126" r="3"/></g>' +
      '<path d="M70 52Q100 40 130 52L121 16H79Z" fill="#c8352b" stroke="#7d1d17" stroke-width="2"/>' +
      '<path d="M72 50Q100 38 128 50" fill="none" stroke="#e8b84b" stroke-width="4"/>' +
      '<path d="M100 16Q132 14 138 40" fill="none" stroke="#e8b84b" stroke-width="3"/><circle cx="138" cy="44" r="5" fill="#e8b84b"/>' +
      '<path d="M66 98Q82 86 100 97Q118 86 134 98Q118 108 100 101Q82 108 66 98Z" fill="#2b1b12"/>';

    const L = 'fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"';

    // ---- THE 7 FACES (+ offline). Edit the one you drew. ----
    const FACES = {
      happy: '<g ' + L + '><path d="M74 82Q84 68 94 82"/><path d="M106 82Q116 68 126 82"/><path d="M88 112Q100 126 112 112"/></g><circle cx="70" cy="96" r="6" fill="#ff8fa3" opacity=".6"/><circle cx="130" cy="96" r="6" fill="#ff8fa3" opacity=".6"/>',
      tired: '<g ' + L + '><path d="M74 80H94"/><path d="M106 80H126"/><path d="M90 116H110"/></g><g fill="none" stroke="#0b3d49" stroke-width="3" stroke-linecap="round"><path d="M76 88Q84 94 92 88"/><path d="M108 88Q116 94 124 88"/></g><text x="156" y="36" font-size="22" font-weight="700" fill="#fff" opacity=".8">z</text>',
      hungry: '<g fill="#fff"><circle cx="84" cy="80" r="9"/><circle cx="116" cy="80" r="9"/></g><g fill="#12313a"><circle cx="84" cy="84" r="4"/><circle cx="116" cy="84" r="4"/></g><ellipse cx="100" cy="116" rx="8" ry="6" fill="#5a1d1d"/><path d="M108 119Q111 128 108 134" fill="none" stroke="#bfe9ff" stroke-width="3" stroke-linecap="round"/><text x="152" y="66" font-size="22" font-weight="700" fill="#fff">~</text>',
      feverish: '<g ' + L + '><path d="M76 71L92 80L76 89"/><path d="M124 71L108 80L124 89"/><path d="M88 116Q94 110 100 116T112 116"/></g><circle cx="68" cy="98" r="7" fill="#ff3b30" opacity=".6"/><circle cx="132" cy="98" r="7" fill="#ff3b30" opacity=".6"/><g fill="none" stroke="#ffb3a8" stroke-width="3" stroke-linecap="round"><path d="M58 30Q50 22 58 14"/><path d="M142 30Q150 22 142 14"/></g>',
      scared: '<g fill="#fff"><circle cx="82" cy="78" r="11"/><circle cx="118" cy="78" r="11"/></g><g fill="#12313a"><circle cx="82" cy="78" r="3"/><circle cx="118" cy="78" r="3"/></g><ellipse cx="100" cy="116" rx="6" ry="8" fill="#5a1d1d"/><path d="M146 66Q140 76 146 80Q152 76 146 66Z" fill="#8fd8ff"/><text x="150" y="40" font-size="28" font-weight="900" fill="#fff">!</text>',
      worried: '<g ' + L + '><path d="M72 68L94 60"/><path d="M128 68L106 60"/><path d="M90 118Q100 108 110 118"/></g><g fill="#fff"><circle cx="84" cy="80" r="8"/><circle cx="116" cy="80" r="8"/></g><g fill="#12313a"><circle cx="87" cy="78" r="3.5"/><circle cx="119" cy="78" r="3.5"/></g><text x="144" y="46" font-size="28" font-weight="900" fill="#fff">?</text>',
      sleeping: '<g ' + L + '><path d="M74 78Q84 88 94 78"/><path d="M106 78Q116 88 126 78"/><path d="M95 114H105"/></g><circle cx="110" cy="113" r="5" fill="none" stroke="#bfe9ff" stroke-width="2"/><text x="150" y="66" font-size="24" font-weight="800" fill="#fff" opacity=".9">Z</text><text x="168" y="46" font-size="16" font-weight="800" fill="#fff" opacity=".7">z</text>',
      offline: '<g ' + L + '><path d="M76 72L92 88M92 72L76 88"/><path d="M108 72L124 88M124 72L108 88"/><path d="M90 116H110"/></g>'
    };

    // Style for the creature (glow follows the mood colour from style.css, own movement per mood).
    const css = '#creature{display:flex;flex-direction:column;align-items:center;margin-bottom:4px}' +
      '#creature svg{width:min(240px,80%);height:auto;filter:drop-shadow(0 0 22px var(--mood));animation:cr-float 3.2s ease-in-out infinite}' +
      '.cr-name{font:700 .8rem ui-monospace,monospace;letter-spacing:.3em;color:var(--mood);margin-top:4px}' +
      '#face{font-size:clamp(1.5rem,4vw,2rem)!important;animation:none!important}' +
      'body[data-mood=scared] #creature svg{animation:cr-shake .35s infinite}' +
      'body[data-mood=feverish] #creature svg{animation:cr-shake .6s infinite}' +
      'body[data-mood=tired] #creature svg,body[data-mood=sleeping] #creature svg{animation:cr-breathe 4s ease-in-out infinite}' +
      'body[data-mood=offline] #creature svg{filter:grayscale(1);opacity:.5;animation:none}' +
      '@keyframes cr-float{50%{transform:translateY(-8px)}}' +
      '@keyframes cr-shake{25%{transform:translateX(-4px)}75%{transform:translateX(4px)}}' +
      '@keyframes cr-breathe{50%{transform:scale(.95);opacity:.8}}';
    const style = document.createElement("style"); style.textContent = css; document.head.appendChild(style);

    const box = document.getElementById("creature");
    if (!box) return;
    box.innerHTML = '<svg viewBox="0 0 200 200" role="img" aria-label="Hanata the guardian beetle">' + BODY + '<g class="cr-face"></g></svg><div class="cr-name">HANATA · حناطة</div>';
    const slot = box.querySelector(".cr-face");
    let last = "";
    function draw() {                       // redraw only when the mood changed
      const mood = document.body.dataset.mood || "offline";
      if (mood === last) return;
      last = mood;
      slot.innerHTML = FACES[mood] || FACES.offline;
    }
    new MutationObserver(draw).observe(document.body, { attributes: true, attributeFilter: ["data-mood"] });
    draw();
  } catch (e) { console.error("creature.js:", e); }   // never break the dashboard
})();