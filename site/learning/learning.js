(() => {
  'use strict';

  function esc(str) {
    return String(str == null ? '' : str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  async function loadLearningData() {
    try {
      const res = await fetch('../data/learning.json', { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const data = await res.json();
      if (data && Array.isArray(data.items)) return data;
    } catch (err) {
      console.warn('[EMPED Learning] Failed to load ../data/learning.json:', err);
    }
    return { version: 1, updated_at: '', items: [] };
  }

  function renderHub(data) {
    const items = Array.isArray(data.items) ? data.items : [];
    const gridEl = document.getElementById('learning-grid');
    const resultEl = document.getElementById('hub-result-summary');
    const updatedEl = document.getElementById('hub-updated-at');
    const dateSelect = document.getElementById('filter-date');
    const sortSelect = document.getElementById('filter-sort');
    const searchInput = document.getElementById('filter-search');
    const tabBtns = Array.from(document.querySelectorAll('.hub-tab-btn'));

    const hanjumCount = items.filter((it) => it.category === 'hanjum').length;
    const paperCount = items.filter((it) => it.category === 'paper').length;

    const setText = (id, val) => {
      const el = document.getElementById(id);
      if (el) el.textContent = String(val);
    };
    setText('stat-total-count', items.length);
    setText('stat-hanjum-count', hanjumCount);
    setText('stat-paper-count', paperCount);
    setText('tab-count-all', items.length);
    setText('tab-count-hanjum', hanjumCount);
    setText('tab-count-paper', paperCount);
    if (updatedEl && data.updated_at) {
      updatedEl.textContent = `UPDATED: ${data.updated_at}`;
    }

    // Populate unique dates (newest first)
    if (dateSelect) {
      const uniqueDates = Array.from(new Set(items.map((it) => it.date).filter(Boolean))).sort((a, b) =>
        b.localeCompare(a)
      );
      uniqueDates.forEach((d) => {
        const opt = document.createElement('option');
        opt.value = d;
        opt.textContent = `${d} 발행분`;
        dateSelect.appendChild(opt);
      });
    }

    const params = new URLSearchParams(window.location.search);
    let activeTab = params.get('tab') || 'all';
    if (!['all', 'hanjum', 'paper'].includes(activeTab)) activeTab = 'all';

    const syncTabUI = () => {
      tabBtns.forEach((btn) => {
        const match = btn.getAttribute('data-tab') === activeTab;
        btn.classList.toggle('is-active', match);
        btn.setAttribute('aria-selected', match ? 'true' : 'false');
      });
    };

    const draw = () => {
      if (!gridEl) return;
      const dateVal = dateSelect ? dateSelect.value : 'all';
      const sortVal = sortSelect ? sortSelect.value : 'latest';
      const q = (searchInput ? searchInput.value : '').trim().toLowerCase();

      let filtered = items.filter((it) => {
        if (activeTab !== 'all' && it.category !== activeTab) return false;
        if (dateVal !== 'all' && it.date !== dateVal) return false;
        if (q) {
          const hay = [
            it.title,
            it.subtitle,
            it.why_know,
            it.badge,
            it.department,
            (it.tags || []).join(' '),
            it.paper_meta ? `${it.paper_meta.original_title} ${it.paper_meta.authors}` : '',
          ]
            .join(' ')
            .toLowerCase();
          if (!hay.includes(q)) return false;
        }
        return true;
      });

      filtered = [...filtered].sort((a, b) => {
        if (sortVal === 'episode_asc') {
          return (a.date || '').localeCompare(b.date || '') || (a.episode_num || 0) - (b.episode_num || 0);
        }
        if (sortVal === 'episode_desc') {
          return (b.episode_num || 0) - (a.episode_num || 0) || (b.date || '').localeCompare(a.date || '');
        }
        return (b.date || '').localeCompare(a.date || '') || (b.episode_num || 0) - (a.episode_num || 0);
      });

      if (resultEl) {
        resultEl.textContent = `SHOWING ${filtered.length} / ${items.length} DECKS`;
      }

      if (!filtered.length) {
        gridEl.innerHTML =
          '<div class="hub-empty"><strong>조건에 맞는 교육 자료가 없어요.</strong><br/>탭이나 날짜·검색어를 초기화해 보세요.</div>';
        return;
      }

      gridEl.innerHTML = filtered
        .map((item) => {
          const isPaper = item.category === 'paper';
          const slideCount = Array.isArray(item.slides) ? item.slides.length : 0;
          const tagsHtml = (item.tags || [])
            .slice(0, 4)
            .map((t) => `<span class="deck-tag">#${esc(t)}</span>`)
            .join('');
          const paperCite = item.paper_meta
            ? `<div class="deck-paper-cite mono">📄 ${esc(item.paper_meta.original_title)} (${esc(item.paper_meta.year)}) · ${esc(item.paper_meta.arxiv_id || item.paper_meta.venue)}</div>`
            : '';

          return `
            <article class="deck-card${isPaper ? ' is-paper' : ''}">
              <div class="deck-card-top mono">
                <span class="deck-card-badge">${esc(item.badge)}</span>
                <span>${esc(item.date)} · ${esc(item.read_minutes || 3)}분 컷</span>
              </div>
              <a class="deck-card-media" href="./deck.html?id=${encodeURIComponent(item.id)}" aria-label="${esc(item.title)} 슬라이드 열기">
                <img src="${esc(item.cover_image)}" alt="${esc(item.cover_alt || item.title)}" loading="lazy" width="1280" height="720" />
                <span class="deck-slide-pill mono">🖼️ ${slideCount}장 슬라이드</span>
              </a>
              <div class="deck-card-body">
                <h2 class="deck-card-title">
                  <a href="./deck.html?id=${encodeURIComponent(item.id)}">${esc(item.title)}</a>
                </h2>
                <p class="deck-card-sub">${esc(item.subtitle)}</p>
                <div class="deck-why-box">
                  <strong>💡 왜 알아야 하나요?</strong> ${esc(item.why_know)}
                </div>
                ${paperCite}
                <div class="deck-tags">${tagsHtml}</div>
                <div class="deck-card-foot">
                  <span class="deck-card-dept mono">${esc(item.department || '')}</span>
                  <a class="deck-open-btn" href="./deck.html?id=${encodeURIComponent(item.id)}">
                    3분 슬라이드 보기 →
                  </a>
                </div>
              </div>
            </article>
          `;
        })
        .join('');
    };

    tabBtns.forEach((btn) => {
      btn.addEventListener('click', () => {
        activeTab = btn.getAttribute('data-tab') || 'all';
        syncTabUI();
        draw();
      });
    });
    if (dateSelect) dateSelect.addEventListener('change', draw);
    if (sortSelect) sortSelect.addEventListener('change', draw);
    if (searchInput) searchInput.addEventListener('input', draw);

    syncTabUI();
    draw();
  }

  function renderVisualHtml(visual, slideTitle) {
    if (!visual) return '';
    const capText = visual.caption || '';
    const srcLink = visual.source_url
      ? `<a class="visual-source-link mono" href="${esc(visual.source_url)}" target="_blank" rel="noopener">${esc(visual.source_label || '원문 보기 ↗')}</a>`
      : '';

    if (visual.type === 'compare') {
      return `
        <div class="visual-stage">
          <div class="visual-compare-grid">
            <div class="visual-compare-pane">
              <span class="compare-label mono">${esc(visual.left_label || 'EMPED 화면')}</span>
              <button type="button" class="visual-img-btn" data-zoom-src="${esc(visual.left_src)}" data-zoom-cap="${esc(visual.left_label || slideTitle)}">
                <img src="${esc(visual.left_src)}" alt="${esc(visual.left_alt || slideTitle)}" />
                <span class="zoom-hint mono">🔍 확대</span>
              </button>
            </div>
            <div class="visual-compare-pane">
              <span class="compare-label is-right mono">${esc(visual.right_label || '원리 비교')}</span>
              <button type="button" class="visual-img-btn" data-zoom-src="${esc(visual.right_src)}" data-zoom-cap="${esc(visual.right_label || slideTitle)}">
                <img src="${esc(visual.right_src)}" alt="${esc(visual.right_alt || slideTitle)}" />
                <span class="zoom-hint mono">🔍 확대</span>
              </button>
            </div>
          </div>
          <div class="visual-caption-bar">
            <span>${esc(capText)}</span>
            ${srcLink}
          </div>
        </div>
      `;
    }

    return `
      <div class="visual-stage">
        <button type="button" class="visual-img-btn" data-zoom-src="${esc(visual.src)}" data-zoom-cap="${esc(capText || slideTitle)}">
          <img src="${esc(visual.src)}" alt="${esc(visual.alt || slideTitle)}" />
          <span class="zoom-hint mono">🔍 눌러서 크게 보기</span>
        </button>
        <div class="visual-caption-bar">
          <span>${esc(capText)}</span>
          ${srcLink}
        </div>
      </div>
    `;
  }

  function renderDeck(data) {
    const items = Array.isArray(data.items) ? data.items : [];
    const scroller = document.getElementById('deck-scroller');
    const dotsWrap = document.getElementById('deck-dots');
    const prevBtn = document.getElementById('deck-prev');
    const nextBtn = document.getElementById('deck-next');
    const counter = document.getElementById('deck-counter');
    const badgeEl = document.getElementById('deck-top-badge');
    const titleEl = document.getElementById('deck-top-title');
    if (!scroller || !items.length) return;

    const params = new URLSearchParams(window.location.search);
    const reqId = params.get('id');
    const deck = items.find((it) => it.id === reqId) || items[0];
    const deckIdx = items.indexOf(deck);
    const otherDecks = items.filter((it) => it.id !== deck.id).slice(0, 2);
    const isPaper = deck.category === 'paper';

    document.title = `${deck.badge} · ${deck.title} — EMPED 교육 자료실`;
    if (badgeEl) {
      badgeEl.textContent = deck.badge;
      badgeEl.classList.toggle('is-paper', isPaper);
    }
    if (titleEl) {
      titleEl.textContent = deck.title;
    }

    const slides = Array.isArray(deck.slides) ? deck.slides : [];
    const glossaryHtml = (deck.glossary || [])
      .slice(0, 3)
      .map(
        (g) => `
        <div class="glossary-card">
          <div class="glossary-head">
            <span class="glossary-icon" aria-hidden="true">${esc(g.icon || '📌')}</span>
            <span>${esc(g.term)}</span>
          </div>
          <p class="glossary-desc">${esc(g.desc)}</p>
        </div>
      `
      )
      .join('');

    scroller.innerHTML = slides
      .map((s, idx) => {
        const isDark = idx % 2 === 1 && !s.is_summary;
        const whyBanner =
          s.why_banner || (idx === 0 && deck.why_know ? `💡 왜 알아야 하나요? ${deck.why_know}` : '');
        const paperStrip =
          idx === 0 && deck.paper_meta
            ? `
          <div class="paper-meta-strip mono">
            <span>📄 ${esc(deck.paper_meta.original_title)} · ${esc(deck.paper_meta.authors)} (${esc(deck.paper_meta.year)})</span>
            <a class="paper-meta-link" href="${esc(deck.paper_meta.url)}" target="_blank" rel="noopener">${esc(deck.paper_meta.arxiv_id || '원문')} ↗</a>
          </div>
        `
            : '';

        const summaryBlocks = s.is_summary
          ? `
          <div class="director-cmd-box">
            <div class="director-cmd-content">
              <span class="director-cmd-label mono">📋 총괄디렉터에게 바로 쓸 지시어 1줄</span>
              <p class="director-cmd-quote" id="director-prompt-text">“${esc(deck.director_prompt || '')}”</p>
            </div>
            <button type="button" class="copy-cmd-btn mono" id="copy-cmd-btn">지시어 복사 📋</button>
          </div>
          <div class="glossary-grid" aria-label="미니 용어 사전">
            ${glossaryHtml}
          </div>
          <div class="deck-next-row">
            <a class="btn-chip" href="./">← 교육 자료실 목록</a>
            ${otherDecks
              .map(
                (od) =>
                  `<a class="btn-chip btn-chip-vermilion" href="./deck.html?id=${encodeURIComponent(od.id)}">다음 보기: ${esc(od.badge)} →</a>`
              )
              .join('')}
          </div>
        `
          : '';

        return `
          <section class="slide${isDark ? ' is-dark' : ''}${s.is_summary ? ' is-summary-slide' : ''}" aria-label="${idx + 1}번 슬라이드">
            <div class="slide-inner">
              <div class="slide-head">
                <span class="slide-kicker mono">${esc(s.kicker || `SLIDE 0${idx + 1}`)}</span>
                <span class="mono" style="font-size:11px;opacity:0.65;">${esc(deck.date)} · ${esc(deck.badge)}</span>
              </div>
              <h1 class="slide-title">${esc(s.title)}</h1>
              ${whyBanner ? `<div class="why-banner">${esc(whyBanner)}</div>` : ''}
              ${paperStrip}
              ${renderVisualHtml(s.visual, s.title)}
              <p class="slide-body">${esc(s.body)}</p>
              <div class="speech-bubble" role="note">
                <span class="speech-tag mono">💬 한 줄 요약</span>
                <p class="speech-text">“${esc(s.speech)}”</p>
              </div>
              ${summaryBlocks}
            </div>
          </section>
        `;
      })
      .join('');

    // Build dots
    const slideEls = Array.from(scroller.querySelectorAll('.slide'));
    if (dotsWrap) {
      dotsWrap.innerHTML = slideEls
        .map(
          (_, i) =>
            `<button type="button" class="deck-dot${i === 0 ? ' is-active' : ''}" aria-label="${i + 1}번 슬라이드"></button>`
        )
        .join('');
    }
    const dotEls = Array.from(document.querySelectorAll('.deck-dot'));

    let currentIdx = 0;
    const setActive = (idx) => {
      currentIdx = Math.max(0, Math.min(slideEls.length - 1, idx));
      if (counter) {
        counter.textContent = `${String(currentIdx + 1).padStart(2, '0')} / ${String(slideEls.length).padStart(2, '0')}`;
      }
      dotEls.forEach((dot, i) => {
        dot.classList.toggle('is-active', i === currentIdx);
        dot.setAttribute('aria-current', i === currentIdx ? 'true' : 'false');
      });
      if (prevBtn) prevBtn.disabled = currentIdx === 0;
      if (nextBtn) nextBtn.disabled = currentIdx === slideEls.length - 1;
    };

    const goTo = (idx) => {
      const clamped = Math.max(0, Math.min(slideEls.length - 1, idx));
      slideEls[clamped].scrollIntoView({ behavior: 'smooth', block: 'start' });
      setActive(clamped);
    };

    if ('IntersectionObserver' in window) {
      const io = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting && entry.intersectionRatio >= 0.5) {
              const i = slideEls.indexOf(entry.target);
              if (i >= 0) setActive(i);
            }
          });
        },
        { root: scroller, threshold: [0.55] }
      );
      slideEls.forEach((s) => io.observe(s));
    }

    dotEls.forEach((dot, i) => dot.addEventListener('click', () => goTo(i)));
    if (prevBtn) prevBtn.addEventListener('click', () => goTo(currentIdx - 1));
    if (nextBtn) nextBtn.addEventListener('click', () => goTo(currentIdx + 1));

    // Copy Director Prompt
    const copyBtn = document.getElementById('copy-cmd-btn');
    if (copyBtn && deck.director_prompt) {
      copyBtn.addEventListener('click', async () => {
        try {
          if (navigator.clipboard && navigator.clipboard.writeText) {
            await navigator.clipboard.writeText(deck.director_prompt);
          } else {
            const ta = document.createElement('textarea');
            ta.value = deck.director_prompt;
            document.body.appendChild(ta);
            ta.select();
            document.execCommand('copy');
            document.body.removeChild(ta);
          }
          copyBtn.textContent = '✓ 복사됨! 총괄에게 붙여넣기';
          copyBtn.classList.add('is-copied');
          setTimeout(() => {
            copyBtn.textContent = '지시어 복사 📋';
            copyBtn.classList.remove('is-copied');
          }, 2200);
        } catch (_) {
          copyBtn.textContent = '직접 드래그해 복사해 주세요';
        }
      });
    }

    // Lightbox zoom
    const lb = document.getElementById('img-lightbox');
    const lbImg = document.getElementById('img-lightbox-img');
    const lbCap = document.getElementById('img-lightbox-cap');
    const lbClose = document.getElementById('img-lightbox-close');

    const closeLb = () => {
      if (lb) lb.hidden = true;
    };
    scroller.querySelectorAll('[data-zoom-src]').forEach((btn) => {
      btn.addEventListener('click', () => {
        if (!lb || !lbImg) return;
        lbImg.src = btn.getAttribute('data-zoom-src') || '';
        lbImg.alt = btn.getAttribute('data-zoom-cap') || '';
        if (lbCap) lbCap.textContent = btn.getAttribute('data-zoom-cap') || '';
        lb.hidden = false;
      });
    });
    if (lbClose) lbClose.addEventListener('click', closeLb);
    if (lb) {
      lb.addEventListener('click', (ev) => {
        if (ev.target === lb) closeLb();
      });
    }

    document.addEventListener('keydown', (ev) => {
      if (lb && !lb.hidden) {
        if (ev.key === 'Escape') closeLb();
        return;
      }
      if (ev.key === 'ArrowRight' || ev.key === 'ArrowDown' || ev.key === 'PageDown') {
        ev.preventDefault();
        goTo(currentIdx + 1);
      } else if (ev.key === 'ArrowLeft' || ev.key === 'ArrowUp' || ev.key === 'PageUp') {
        ev.preventDefault();
        goTo(currentIdx - 1);
      }
    });

    setActive(0);
    // Keep reference to deckIdx for future telemetry if needed
    void deckIdx;
  }

  async function init() {
    const data = await loadLearningData();
    const page = document.body.getAttribute('data-page');
    if (page === 'deck') {
      renderDeck(data);
    } else {
      renderHub(data);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
