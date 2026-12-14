/* KeepMyMacAwake 官网脚本。无依赖。
   唯一的网络请求：向 GitHub API 查询最新版本，失败时保留页面里写好的 v0.6.1 链接。
   App 演示只在页面里模拟计时，不读取也不修改访客电脑的任何设置。 */
(function () {
  'use strict';

  var $ = function (sel, root) { return (root || document).querySelector(sel); };
  var $$ = function (sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); };
  var pad = function (n) { return n < 10 ? '0' + n : '' + n; };

  /* ---------- 导航：滚动后加半透明底 ---------- */
  var nav = $('.nav');
  if (nav) {
    var onScroll = function () { nav.classList.toggle('is-scrolled', window.scrollY > 8); };
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();
  }

  /* ---------- 单选组：方向键切换，整组一个 Tab 停靠点 ---------- */
  function setupRadioGroup(group, onSelect) {
    var radios = $$('[role="radio"]', group);
    function select(el, focus) {
      radios.forEach(function (r) {
        var on = r === el;
        r.setAttribute('aria-checked', on ? 'true' : 'false');
        r.tabIndex = on ? 0 : -1;
      });
      if (focus) el.focus();
      onSelect(el);
    }
    radios.forEach(function (r, i) {
      r.addEventListener('click', function () { select(r, false); });
      r.addEventListener('keydown', function (e) {
        var d = 0;
        if (e.key === 'ArrowRight' || e.key === 'ArrowDown') d = 1;
        else if (e.key === 'ArrowLeft' || e.key === 'ArrowUp') d = -1;
        else return;
        e.preventDefault();
        select(radios[(i + d + radios.length) % radios.length], true);
      });
    });
    return {
      set: function (match) {
        radios.forEach(function (r) {
          var on = match(r);
          r.setAttribute('aria-checked', on ? 'true' : 'false');
          r.tabIndex = on ? 0 : -1;
        });
        if (!radios.some(function (r) { return r.tabIndex === 0; }) && radios[0]) radios[0].tabIndex = 0;
      }
    };
  }

  /* ---------- App 演示 ---------- */
  // 默认值与 specs/scenes.json、macos/core/Preferences.swift 一致。
  var SCENES = {
    travel:  { name: '外出合盖', minutes: 120, screen: 'auto', lid: true,  ac: false, net: true },
    plugged: { name: '接电合盖', minutes: -1,  screen: 'auto', lid: true,  ac: true,  net: false },
    daily:   { name: '日常',     minutes: 60,  screen: 'auto', lid: false, ac: true,  net: false },
    night:   { name: '夜间',     minutes: 480, screen: 'dim',  lid: false, ac: true,  net: false }
  };
  var SCREEN_NAMES = { auto: '自动关闭', on: '常亮', dim: '调暗' };
  var MIN_BATTERY = 20;          // 电量下限默认值
  var MAX_TOTAL = 24 * 3600;     // 加时后累计不超过 24 小时
  var EXTEND = 15 * 60;

  var demo = $('#demo');
  if (demo) initDemo();

  function initDemo() {
    var el = {
      dot: $('#st-dot'), label: $('#st-label'), last: $('#st-last'), lastText: $('#st-last-text'),
      badge: $('#st-badge'), badgeIc: $('#st-badge-ic'), badgeText: $('#st-badge-text'),
      count: $('#st-count'), endK: $('#st-end-k'), endV: $('#st-end-v'), ticks: $('#st-ticks'),
      idle: $('#view-idle'), run: $('#view-run'),
      start: $('#btn-start'), stop: $('#btn-stop'), plus: $('#btn-plus'), ff: $('#btn-ff'),
      acVal: $('#opt-ac-val'),
      runStart: $('#run-start'), runElapsed: $('#run-elapsed'), runTotal: $('#run-total'),
      runScreen: $('#run-screen'), runLid: $('#run-lid'), runConds: $('#run-conds'),
      mbItem: $('#mb-item'), mbCup: $('#mb-cup'), mbTime: $('#mb-time'), live: $('#demo-live')
    };
    var s = { scene: 'travel', phase: 'idle', startAt: 0, endAt: 0, total: 0, last: null };
    applyScene('travel');

    var scenesGroup = setupRadioGroup($('.scenes', demo), function (r) { applyScene(r.dataset.scene); render(); });
    var durGroup = setupRadioGroup($('#seg-dur'), function (r) { s.minutes = parseInt(r.dataset.min, 10); render(); });
    var screenGroup = setupRadioGroup($('#seg-screen'), function (r) { s.screen = r.dataset.screen; render(); });
    var switches = $$('.switch', demo);
    switches.forEach(function (sw) {
      sw.addEventListener('click', function () {
        s[sw.dataset.opt] = !s[sw.dataset.opt];
        render();
      });
    });

    el.start.addEventListener('click', start);
    el.stop.addEventListener('click', function () { stop('手动停止'); el.start.focus(); });
    el.plus.addEventListener('click', extend);
    el.ff.addEventListener('click', function () {
      if (s.phase !== 'running' || !s.endAt) return;
      // 快进只改演示里的结束时刻，保持“已剩比例”可见
      s.endAt = Date.now() + 5000;
      tick();
    });

    // 页面里其他位置的“演示这个场景”按钮
    $$('[data-demo-scene]').forEach(function (b) {
      b.addEventListener('click', function () {
        if (s.phase === 'running') stop('手动停止');
        applyScene(b.dataset.demoScene);
        render();
        var reduce = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
        demo.scrollIntoView({ behavior: reduce ? 'auto' : 'smooth', block: 'center' });
        el.start.focus({ preventScroll: true });
        say('演示已切换到“' + SCENES[s.scene].name + '”场景');
      });
    });

    render();
    setInterval(tick, 250);

    function applyScene(key) {
      var d = SCENES[key];
      s.scene = key; s.minutes = d.minutes; s.screen = d.screen; s.lid = d.lid; s.ac = d.ac; s.net = d.net;
    }
    function adjusted() {
      var d = SCENES[s.scene];
      return s.minutes !== d.minutes || s.screen !== d.screen || s.lid !== d.lid || s.ac !== d.ac || s.net !== d.net;
    }
    function say(t) { if (el.live) el.live.textContent = t; }

    function start() {
      var now = Date.now();
      s.phase = 'running'; s.startAt = now;
      if (s.minutes > 0) { s.total = s.minutes * 60; s.endAt = now + s.total * 1000; }
      else { s.total = 0; s.endAt = 0; }
      render();
      el.stop.focus();
      say('演示：已开始，' + SCENES[s.scene].name + '，' + durationText(s.minutes));
    }
    function stop(reason) {
      s.phase = 'idle';
      s.last = { at: clock(new Date()), reason: reason };
      render();
      say('演示：已结束，' + reason);
    }
    function extend() {
      if (s.phase !== 'running' || !s.endAt || s.total + EXTEND > MAX_TOTAL) return;
      s.total += EXTEND; s.endAt += EXTEND * 1000;
      render();
      say('演示：已加 15 分钟');
    }
    function tick() {
      if (s.phase === 'running' && s.endAt && Date.now() >= s.endAt) {
        var hadFocus = demo.contains(document.activeElement);
        stop('时间到');
        if (hadFocus) el.start.focus();
        return;
      }
      if (s.phase === 'running') renderRunning(); else renderIdleClock();
    }

    function render() {
      var running = s.phase === 'running';
      // 两个视图与按钮
      if (el.idle.hidden !== running) {
        // 只在切换视图时播放一次淡入，首屏不依赖动画
        var entering = running ? el.run : el.idle;
        entering.classList.remove('is-entering');
        void entering.offsetWidth;
        entering.classList.add('is-entering');
      }
      el.idle.hidden = running; el.run.hidden = !running;
      el.start.hidden = running; el.stop.hidden = !running;
      el.plus.hidden = !running || !s.endAt;
      el.ff.hidden = !running || !s.endAt;
      // 徽标
      el.badge.classList.toggle('badge--dark', s.lid);
      el.badgeIc.setAttribute('href', s.lid ? '#i-lid-closed' : '#i-lid-open');
      el.badgeText.textContent = s.lid ? '可合盖' : '需开盖';
      // 选项控件
      scenesGroup.set(function (r) { return r.dataset.scene === s.scene; });
      durGroup.set(function (r) { return parseInt(r.dataset.min, 10) === s.minutes; });
      screenGroup.set(function (r) { return r.dataset.screen === s.screen; });
      switches.forEach(function (sw) { sw.setAttribute('aria-checked', s[sw.dataset.opt] ? 'true' : 'false'); });
      $$('.scene', demo).forEach(function (b) { $('.scene__dot', b).hidden = !(b.dataset.scene === s.scene && adjusted()); });
      el.acVal.textContent = s.ac ? '拔电即停' : '可用电池，' + MIN_BATTERY + '% 停';
      // 状态区
      el.dot.classList.toggle('is-on', running);
      el.mbItem.classList.toggle('is-on', running);
      el.mbCup.setAttribute('href', running ? '#i-menubar-on' : '#i-menubar-off');
      if (running) {
        el.label.textContent = '保持唤醒中 · ' + SCENES[s.scene].name;
        el.last.hidden = true;
        el.runStart.textContent = clock(new Date(s.startAt));
        el.runScreen.textContent = SCREEN_NAMES[s.screen];
        el.runLid.textContent = s.lid ? '开' : '关';
        el.runConds.innerHTML = conditions();
        renderRunning();
      } else {
        el.label.textContent = '未开启';
        el.last.hidden = !s.last;
        if (s.last) el.lastText.textContent = '上次 · ' + s.last.at + ' ' + s.last.reason;
        el.count.innerHTML = s.minutes > 0 ? countHTML(s.minutes * 60, false) : '<span class="num num--text">不限时</span>';
        el.ticks.style.width = '0';
        el.ticks.classList.remove('is-open-ended');
        el.mbTime.textContent = '';
        renderIdleClock();
      }
    }
    function renderIdleClock() {
      if (s.minutes > 0) { el.endK.textContent = '至'; el.endV.textContent = dayClock(new Date(Date.now() + s.minutes * 60000)); }
      else { el.endK.textContent = '结束'; el.endV.textContent = '手动停止'; }
    }
    function renderRunning() {
      var now = Date.now();
      var elapsed = Math.max(0, Math.floor((now - s.startAt) / 1000));
      el.runElapsed.textContent = spanText(elapsed);
      if (s.endAt) {
        var left = Math.max(0, Math.ceil((s.endAt - now) / 1000));
        el.count.innerHTML = countHTML(left, true);
        el.endK.textContent = '结束'; el.endV.textContent = dayClock(new Date(s.endAt));
        el.ticks.classList.remove('is-open-ended');
        el.ticks.style.width = Math.min(100, left / s.total * 100).toFixed(2) + '%';
        el.runTotal.textContent = durationText(s.total / 60);
        el.mbTime.textContent = left >= 3600 ? Math.floor(left / 3600) + 'h' + pad(Math.floor(left % 3600 / 60)) + 'm' : pad(Math.floor(left / 60)) + ':' + pad(left % 60);
        var capped = s.total + EXTEND > MAX_TOTAL;
        el.plus.disabled = capped;
        el.plus.title = capped ? '累计最多 24 小时' : '';
      } else {
        el.count.innerHTML = '<span class="num num--text">不限时</span>';
        el.endK.textContent = '结束'; el.endV.textContent = '手动停止';
        el.ticks.classList.add('is-open-ended');
        el.ticks.style.width = '100%';
        el.runTotal.textContent = '不限时';
        el.mbTime.textContent = '';
      }
    }

    function condRow(icon, name, value, off) {
      return '<div class="arow arow--ro"><svg class="ic" aria-hidden="true"><use href="#i-' + icon + '"/></svg><span' + (off ? ' class="k"' : '') + '>' + name + '</span>' +
        (off ? '<span class="tag">未启用</span>' : '') + '<span class="grow"></span><span' + (off ? ' class="k"' : '') + '>' + value + '</span></div>';
    }
    function conditions() {
      var h = condRow('hourglass', '时间到', s.endAt ? dayClock(new Date(s.endAt)) : '不限时，手动停止');
      h += s.ac ? condRow('bolt', '仅接电', '拔电即停') : condRow('battery', '电量下限', MIN_BATTERY + '%');
      h += condRow('wifi', '断网即停', s.net ? '已启用' : '', !s.net);
      h += condRow('thermo', '散热保护', '始终开启');
      return h;
    }
    // 大数字：≥1 小时显示 时/分（运行中再带小号秒数），不足 1 小时显示 分/秒
    function countHTML(sec, live) {
      var h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), x = sec % 60, o = '';
      if (h > 0) {
        o += '<span class="num">' + h + '</span><span class="unit">小时</span>';
        if (m > 0 || live) o += '<span class="num">' + (live ? pad(m) : m) + '</span><span class="unit">分</span>';
        if (live) o += '<span class="num num--s">' + pad(x) + '</span><span class="unit">秒</span>';
      } else if (live) {
        o += '<span class="num">' + m + '</span><span class="unit">分</span><span class="num">' + pad(x) + '</span><span class="unit">秒</span>';
      } else {
        o += '<span class="num">' + m + '</span><span class="unit">分钟</span>';
      }
      return o;
    }
  }

  function clock(d) { return pad(d.getHours()) + ':' + pad(d.getMinutes()); }
  function dayClock(d) {
    var a = new Date(); a.setHours(0, 0, 0, 0);
    var b = new Date(d); b.setHours(0, 0, 0, 0);
    var days = Math.round((b - a) / 86400000);
    return (days <= 0 ? '今天' : days === 1 ? '明天' : '后天') + ' ' + clock(d);
  }
  function durationText(min) {
    if (!(min > 0)) return '不限时';
    var h = Math.floor(min / 60), m = Math.round(min % 60);
    return (h ? h + ' 小时' : '') + (h && m ? ' ' : '') + (m ? m + (h ? ' 分' : ' 分钟') : '');
  }
  function spanText(sec) {
    var h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), x = sec % 60;
    if (h) return h + ' 小时 ' + m + ' 分';
    if (m) return m + ' 分 ' + pad(x) + ' 秒';
    return x + ' 秒';
  }

  /* ---------- 常见问题：一次只开一条 ---------- */
  $$('[data-accordion]').forEach(function (acc) {
    var items = $$('.faq__item', acc);
    var buttons = items.map(function (it) { return $('.faq__q', it); });
    function setOpen(item, open) {
      item.classList.toggle('is-open', open);
      $('.faq__q', item).setAttribute('aria-expanded', open ? 'true' : 'false');
    }
    buttons.forEach(function (btn, i) {
      btn.addEventListener('click', function () {
        var willOpen = !items[i].classList.contains('is-open');
        items.forEach(function (it) { setOpen(it, false); });
        if (willOpen) setOpen(items[i], true);
      });
      btn.addEventListener('keydown', function (e) {
        var j = -1;
        if (e.key === 'ArrowDown') j = (i + 1) % buttons.length;
        else if (e.key === 'ArrowUp') j = (i - 1 + buttons.length) % buttons.length;
        else if (e.key === 'Home') j = 0;
        else if (e.key === 'End') j = buttons.length - 1;
        if (j < 0) return;
        e.preventDefault();
        buttons[j].focus();
      });
    });
  });

  /* ---------- 手机、平板：提示到 Mac 上下载，并可复制本页链接 ---------- */
  var ua = navigator.userAgent || '';
  var isMobile = /iPhone|iPad|iPod|Android/i.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1);
  if (isMobile) $$('[data-mobile-hint]').forEach(function (n) { n.hidden = false; });

  $$('[data-copy-link]').forEach(function (btn) {
    var label = $('[data-copy-label]', btn);
    var timer = 0;
    btn.addEventListener('click', function () {
      var url = location.href.split('#')[0];
      copyText(url).then(function () { feedback('已复制'); }, function () { feedback('复制失败，请手动复制地址栏'); });
    });
    function feedback(t) {
      label.textContent = t;
      clearTimeout(timer);
      timer = setTimeout(function () { label.textContent = '复制链接'; }, 2400);
      var live = $('#demo-live');
      if (live) live.textContent = t;
    }
  });
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolve, reject) {
      var ta = document.createElement('textarea');
      ta.value = text; ta.setAttribute('readonly', '');
      ta.style.cssText = 'position:fixed;top:0;left:0;opacity:0';
      document.body.appendChild(ta);
      ta.select(); ta.setSelectionRange(0, text.length);
      var ok = false;
      try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
      document.body.removeChild(ta);
      ok ? resolve() : reject(new Error('copy failed'));
    });
  }

  /* ---------- 下载链接：取最新一个带 DMG 的版本（Pre-release 也算），失败保持默认 ---------- */
  var API = 'https://api.github.com/repos/diguike/KeepMyMacAwake/releases?per_page=10';
  var ASSET_PREFIX = 'https://github.com/diguike/KeepMyMacAwake/releases/download/';
  function assetBy(release, test) {
    var list = release.assets || [];
    for (var i = 0; i < list.length; i++) {
      var a = list[i];
      if (a && typeof a.name === 'string' && typeof a.browser_download_url === 'string' &&
          a.browser_download_url.indexOf(ASSET_PREFIX) === 0 && test(a.name)) return a;
    }
    return null;
  }
  function applyRelease(release) {
    // A cached API response must not downgrade the page to a revoked preview.
    var parts = String(release.tag_name || '').replace(/^v/i, '').split('.').map(Number);
    if (parts[0] === 0 && (parts[1] < 6 || (parts[1] === 6 && parts[2] < 1))) return false;
    var dmg = assetBy(release, function (n) { return /\.dmg$/i.test(n); });
    if (!dmg) return false;
    var zip = assetBy(release, function (n) { return /\.zip$/i.test(n); });
    var sums = assetBy(release, function (n) { return /^SHA256SUMS/i.test(n); });
    var tag = String(release.tag_name || '');
    var version = tag.replace(/^v/i, '');
    if (!/^\d+(\.\d+){1,3}([-+.][0-9A-Za-z.-]+)?$/.test(version)) return false;
    $$('[data-dl="dmg"]').forEach(function (a) { a.href = dmg.browser_download_url; });
    if (zip) $$('[data-dl="zip"]').forEach(function (a) { a.href = zip.browser_download_url; });
    if (sums) $$('[data-dl="sums"]').forEach(function (a) { a.href = sums.browser_download_url; });
    $$('[data-version]').forEach(function (n) { n.textContent = (n.dataset.version === 'v' ? 'v' : '') + version; });
    $$('[data-dl-name]').forEach(function (n) { n.textContent = dmg.name; });
    document.documentElement.dataset.release = version;
    return true;
  }
  if (window.fetch) {
    var ctrl = window.AbortController ? new AbortController() : null;
    var timeout = setTimeout(function () { if (ctrl) ctrl.abort(); }, 6000);
    fetch(API, { headers: { Accept: 'application/vnd.github+json' }, signal: ctrl ? ctrl.signal : undefined })
      .then(function (r) { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); })
      .then(function (list) {
        if (!Array.isArray(list)) return;
        for (var i = 0; i < list.length; i++) {
          if (list[i] && !list[i].draft && applyRelease(list[i])) break;
        }
      })
      .catch(function () { /* 保持默认的 v0.6.1 链接 */ })
      .then(function () { clearTimeout(timeout); });
  }
})();
