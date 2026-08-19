(() => {
  'use strict';

  const SIDEBAR_KEY = 'cubeforge-ui-sidebar-collapsed';
  const DENSITY_KEY = 'cubeforge-ui-density';
  const densities = ['compact', 'comfortable'];

  const safeGet = key => {
    try { return localStorage.getItem(key); } catch { return null; }
  };
  const safeSet = (key, value) => {
    try { localStorage.setItem(key, value); } catch {}
  };

  const preferredDensity = () => {
    const stored = safeGet(DENSITY_KEY);
    if (densities.includes(stored)) return stored;
    return innerWidth <= 1500 || innerHeight <= 820 ? 'compact' : 'comfortable';
  };

  const applyDensity = density => {
    const normalized = densities.includes(density) ? density : preferredDensity();
    document.body.classList.toggle('density-compact', normalized === 'compact');
    document.body.classList.toggle('density-comfortable', normalized === 'comfortable');
    document.body.dataset.density = normalized;
    const button = document.querySelector('#densityToggle');
    if (button) {
      button.textContent = normalized === 'compact' ? '▦ Kompakt' : '▤ Wygodny';
      button.title = `Gęstość interfejsu: ${normalized}`;
      button.setAttribute('aria-pressed', String(normalized === 'compact'));
    }
    safeSet(DENSITY_KEY, normalized);
  };

  const applySidebar = collapsed => {
    document.body.classList.toggle('sidebar-collapsed', collapsed);
    const button = document.querySelector('#sidebarToggle');
    if (button) {
      button.textContent = collapsed ? '☷' : '☰';
      button.title = collapsed ? 'Pokaż nawigację' : 'Ukryj nawigację';
      button.setAttribute('aria-expanded', String(!collapsed));
    }
    safeSet(SIDEBAR_KEY, collapsed ? '1' : '0');
  };

  const toggleDensity = () => {
    applyDensity(document.body.dataset.density === 'compact' ? 'comfortable' : 'compact');
  };

  const addInspectorStat = (container, value, label) => {
    const stat = document.createElement('span');
    const strong = document.createElement('b');
    const caption = document.createElement('small');
    strong.textContent = value;
    caption.textContent = label;
    stat.append(strong, caption);
    container.append(stat);
  };

  const selectAssetCard = card => {
    const inspector = document.querySelector('#assetInspector');
    if (!inspector || !card) return;
    document.querySelectorAll('.asset-card.is-selected').forEach(node => node.classList.remove('is-selected'));
    card.classList.add('is-selected');

    const media = card.dataset.assetThumbnail
      ? Object.assign(document.createElement('img'), { src: card.dataset.assetThumbnail, alt: card.dataset.assetName || '' })
      : Object.assign(document.createElement('div'), { className: 'asset-inspector-placeholder', textContent: '▦' });
    const copy = document.createElement('div');
    copy.className = 'asset-inspector-copy';
    const label = Object.assign(document.createElement('span'), { className: 'asset-inspector-label', textContent: 'WYBRANY ASSET' });
    const title = Object.assign(document.createElement('h2'), { textContent: card.dataset.assetName || card.dataset.assetId || 'Asset' });
    const id = Object.assign(document.createElement('code'), { textContent: card.dataset.assetId || '' });
    const stats = document.createElement('div');
    stats.className = 'asset-inspector-stats';
    addInspectorStat(stats, card.dataset.assetCategory || 'inne', 'kategoria');
    addInspectorStat(stats, card.dataset.assetVoxels || '0', 'voxeli');
    addInspectorStat(stats, card.dataset.assetUses || '0', 'użyć');
    const ref = Object.assign(document.createElement('p'), { textContent: card.dataset.assetRef || 'Asset zapisany w bibliotece CubeForge.' });
    const actions = document.createElement('div');
    actions.className = 'actions';
    const details = Object.assign(document.createElement('button'), { id: 'assetInspectorDetails', textContent: 'Szczegóły i użycia' });
    const edit = Object.assign(document.createElement('button'), { id: 'assetInspectorEdit', className: 'primary', textContent: 'Otwórz w Modelerze' });
    actions.append(details, edit);
    copy.append(label, title, id, stats, ref, actions);
    inspector.replaceChildren(media, copy);
  };

  const openSelectedAsset = edit => {
    const card = document.querySelector('.asset-card.is-selected');
    if (!card || typeof card.onclick !== 'function') return;
    card.onclick();
    if (edit) document.querySelector('#editAssetBtn')?.click();
  };

  const handleWorkspaceClick = event => {
    const card = event.target.closest?.('.asset-card');
    if (card) {
      event.preventDefault();
      event.stopImmediatePropagation();
      selectAssetCard(card);
      return;
    }
    if (event.target.closest?.('#assetInspectorDetails')) {
      event.preventDefault();
      event.stopImmediatePropagation();
      openSelectedAsset(false);
      return;
    }
    if (event.target.closest?.('#assetInspectorEdit')) {
      event.preventDefault();
      event.stopImmediatePropagation();
      openSelectedAsset(true);
      return;
    }
    if (event.target.closest?.('#emptyOpenModeler')) {
      event.preventDefault();
      document.querySelector('#openModelerFromLibrary')?.click();
      return;
    }
    if (event.target.closest?.('#clearAssetFilters')) {
      event.preventDefault();
      const search = document.querySelector('#assetSearch');
      if (search) {
        search.value = '';
        search.dispatchEvent(new Event('input', { bubbles: true }));
      }
      setTimeout(() => {
        const category = document.querySelector('#assetCategoryFilter');
        if (!category) return;
        category.value = 'all';
        category.dispatchEvent(new Event('input', { bubbles: true }));
      });
    }
  };

  const init = () => {
    applySidebar(safeGet(SIDEBAR_KEY) === '1');
    applyDensity(preferredDensity());
    document.querySelector('#sidebarToggle')?.addEventListener('click', () => {
      applySidebar(!document.body.classList.contains('sidebar-collapsed'));
    });
    document.querySelector('#densityToggle')?.addEventListener('click', toggleDensity);
    document.addEventListener('click', handleWorkspaceClick, true);
    addEventListener('keydown', event => {
      if (event.ctrlKey && !event.shiftKey && event.key.toLowerCase() === 'b') {
        event.preventDefault();
        applySidebar(!document.body.classList.contains('sidebar-collapsed'));
      }
      if (event.ctrlKey && event.shiftKey && event.key.toLowerCase() === 'd') {
        event.preventDefault();
        toggleDensity();
      }
    });
  };

  window.CubeForgeShell = Object.freeze({ init, applyDensity, applySidebar });
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init, { once: true });
  else init();
})();
