/* Kreator rasy - skladanie postaci z gotowych modeli czesci.
 *
 * Uzywa DOKLADNIE tej listy czesci co Animation Studio, wiec to, co tu
 * zlozysz, jest tym, co potem animujesz. Zadnego tlumaczenia miedzy
 * narzedziami.
 *
 * Sedno problemu, ktory to rozwiazuje: loader gry centruje kazdy model na
 * jego wlasnym bounding boxie. Czesc o parzystej szerokosci ma srodek na
 * KRAWEDZI voxela, nieparzysta na SRODKU voxela. Dlatego tulow 12 i para
 * butow 6+1+6=13 rozjezdzaja sie o pol kratki - i wlasnie tak Cube World
 * robi buty wystajace po 0,5 z kazdej strony. Tutaj widzisz to wprost
 * i ustawiasz swiadomie, zamiast dostawac przypadkiem.
 */
(() => {
  'use strict';

  /* Zrodlo prawdy: ANIMATION_RIGS.humanoid z glownego CubeForge. */
  const RIG = {
    humanoid: ['root', 'body', 'head', 'arm_l', 'arm_r', 'hand_l', 'hand_r',
      'leg_l', 'leg_r', 'weapon', 'shield', 'tail'],
    creature: ['root', 'body', 'head', 'leg_fl', 'leg_fr', 'leg_bl', 'leg_br',
      'tail', 'wing_l', 'wing_r'],
  };
  /* Miecz w dloni to czesc `weapon`. Te dwie sa dodatkowe: bron schowana. */
  const STOW = ['sheath_back', 'sheath_hip'];
  const ATTACHMENTS = ['weapon', 'shield', ...STOW];

  const LABELS = {
    root: 'Punkt zerowy', body: 'Tułów', head: 'Głowa',
    arm_l: 'Ramię lewe', arm_r: 'Ramię prawe', hand_l: 'Dłoń lewa', hand_r: 'Dłoń prawa',
    leg_l: 'Noga lewa', leg_r: 'Noga prawa', weapon: 'Broń w dłoni', shield: 'Tarcza',
    tail: 'Ogon', sheath_back: 'Broń na plecach', sheath_hip: 'Broń przy pasie',
    leg_fl: 'Łapa przód-lewa', leg_fr: 'Łapa przód-prawa',
    leg_bl: 'Łapa tył-lewa', leg_br: 'Łapa tył-prawa',
    wing_l: 'Skrzydło lewe', wing_r: 'Skrzydło prawe',
  };

  const state = {
    profile: 'humanoid',
    id: 'nowa_rasa_male_body_type_1',
    race_id: '', gender: 'male', body_type: 'body_type_1', scale: 1,
    parts: {},          // part -> { model, offset:[x,y,z] }
    models: [],         // biblioteka z pliku gry
    rigs: [],           // zapisane zestawy z data.character_rigs
  };

  const bbox = model => {
    const v = model?.voxels || [];
    if (!v.length) return null;
    const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
    for (const cell of v) for (let i = 0; i < 3; i++) {
      lo[i] = Math.min(lo[i], cell.position[i]);
      hi[i] = Math.max(hi[i], cell.position[i]);
    }
    return { lo, hi, size: [hi[0] - lo[0] + 1, hi[1] - lo[1] + 1, hi[2] - lo[2] + 1] };
  };

  /* Ta sama matematyka co w kostka_database.gd: origin w srodku bboxu w X i Z,
     przy dole w Y. Dzieki temu podglad klamie tak samo jak gra. */
  const originOf = box => [(box.lo[0] + box.hi[0] + 1) / 2, box.lo[1], (box.lo[2] + box.hi[2] + 1) / 2];

  const modelFor = part => state.models.find(m => m.id === state.parts[part]?.model) || null;

  const parityNote = part => {
    const model = modelFor(part);
    const torso = modelFor('body');
    if (!model || !torso) return '';
    const a = bbox(model), b = bbox(torso);
    if (!a || !b) return '';
    const same = (a.size[0] % 2) === (b.size[0] % 2);
    return same
      ? `szer. ${a.size[0]} · licuje z tułowiem`
      : `szer. ${a.size[0]} · przesunięcie 0,5 kratki`;
  };

  /* --------------------------------------------------------------- podglad */

  function paint(canvas, axis) {
    const g = canvas.getContext('2d');
    const W = canvas.width, H = canvas.height;
    g.clearRect(0, 0, W, H);
    g.fillStyle = '#0c1114';
    g.fillRect(0, 0, W, H);

    const drawn = [];
    for (const part of activeParts()) {
      const model = modelFor(part);
      if (!model) continue;
      const box = bbox(model);
      if (!box) continue;
      drawn.push({ part, model, box, off: state.parts[part].offset || [0, 0, 0] });
    }
    if (!drawn.length) {
      g.fillStyle = '#6d7f7a';
      g.font = '12px system-ui';
      g.fillText('Przypisz model do części, żeby zobaczyć sylwetkę.', 14, 22);
      return;
    }

    // wspolny zakres, zeby oba widoki mialy te sama skale
    let lo = Infinity, hi = -Infinity, top = Infinity, bot = -Infinity;
    for (const d of drawn) {
      const o = originOf(d.box);
      const h = axis === 'front' ? 0 : 2;
      lo = Math.min(lo, d.box.lo[h] - o[h] + d.off[h]);
      hi = Math.max(hi, d.box.hi[h] + 1 - o[h] + d.off[h]);
      top = Math.min(top, d.box.lo[1] - o[1] + d.off[1]);
      bot = Math.max(bot, d.box.hi[1] + 1 - o[1] + d.off[1]);
    }
    const pad = 2;
    const cell = Math.max(2, Math.min((W - 24) / (hi - lo + pad * 2), (H - 24) / (bot - top + pad * 2)));
    const px = u => (W / 2) + (u - (lo + hi) / 2) * cell;
    const py = v => (H - 12) - (v - top) * cell - 0;

    // siatka co kratke + os symetrii tulowia
    g.strokeStyle = '#1c262b';
    g.lineWidth = 1;
    for (let u = Math.floor(lo) - pad; u <= Math.ceil(hi) + pad; u++) {
      g.beginPath(); g.moveTo(px(u), 0); g.lineTo(px(u), H); g.stroke();
    }
    g.strokeStyle = '#3d5a63';
    g.beginPath(); g.moveTo(px(0), 0); g.lineTo(px(0), H); g.stroke();

    for (const d of drawn) {
      const o = originOf(d.box);
      const h = axis === 'front' ? 0 : 2;
      const seen = new Set();
      for (const v of d.model.voxels) {
        const u = v.position[h] - o[h] + d.off[h];
        const y = v.position[1] - o[1] + d.off[1];
        const key = u + '|' + y;
        if (seen.has(key)) continue;
        seen.add(key);
        g.fillStyle = v.color || '#8fbf6a';
        g.fillRect(px(u), py(y + 1), Math.ceil(cell), Math.ceil(cell));
      }
    }
  }

  const activeParts = () => (RIG[state.profile] || RIG.humanoid)
    .concat(state.profile === 'humanoid' ? STOW : [])
    .filter(p => p !== 'root');

  /* ------------------------------------------------------------------- UI */

  function rowsHtml() {
    return activeParts().map(part => {
      const cfg = state.parts[part] || { model: '', offset: [0, 0, 0] };
      const options = ['<option value="">— brak —</option>'].concat(
        state.models.map(m => `<option value="${m.id}"${m.id === cfg.model ? ' selected' : ''}>${m.name || m.id}</option>`)
      ).join('');
      const off = cfg.offset || [0, 0, 0];
      return `<tr data-part="${part}">
        <td class="rp-name">${LABELS[part] || part}<small>${part}</small></td>
        <td><select class="rp-model">${options}</select></td>
        <td><input class="rp-off" data-axis="0" type="number" step="0.5" value="${off[0]}"></td>
        <td><input class="rp-off" data-axis="1" type="number" step="0.5" value="${off[1]}"></td>
        <td><input class="rp-off" data-axis="2" type="number" step="0.5" value="${off[2]}"></td>
        <td class="rp-parity">${parityNote(part)}</td>
      </tr>`;
    }).join('');
  }

  function render(host) {
    host.innerHTML = `
      <div class="rig-head">
        <label>Zapisany zestaw<select id="rigExisting"><option value="">— nowy zestaw —</option>${state.rigs.map(rig=>`<option value="${rig.id}"${rig.id===state.id?' selected':''}>${rig.name||rig.id}</option>`).join('')}</select></label>
        <label>Rasa<input id="rigRace" value="${state.race_id}"></label>
        <label>Wariant<select id="rigGender"><option value="male">male</option><option value="female">female</option></select></label>
        <label>Typ ciała<select id="rigBody"><option value="body_type_1">body type 1</option><option value="body_type_2">body type 2</option></select></label>
        <label>Skala<input id="rigScale" type="number" step="0.05" min="0.4" max="2" value="${state.scale}"></label>
        <button id="rigSave" class="primary">Zapisz zestaw</button>
      </div>
      <div class="rig-grid">
        <div class="rig-table-wrap"><table class="rig-table">
          <thead><tr><th>Część</th><th>Model</th><th>X</th><th>Y</th><th>Z</th><th>Parzystość</th></tr></thead>
          <tbody id="rigRows">${rowsHtml()}</tbody></table></div>
        <div class="rig-views">
          <div><span class="hint">Widok z przodu — tu widać wystawanie o 0,5</span>
            <canvas id="rigFront" width="330" height="420"></canvas></div>
          <div><span class="hint">Widok z boku</span>
            <canvas id="rigSide" width="330" height="420"></canvas></div>
        </div>
      </div>`;
    host.querySelector('#rigGender').value = state.gender;
    host.querySelector('#rigBody').value = state.body_type;
    wire(host);
    repaint(host);
  }

  function repaint(host) {
    paint(host.querySelector('#rigFront'), 'front');
    paint(host.querySelector('#rigSide'), 'side');
    host.querySelectorAll('tr[data-part]').forEach(tr => {
      tr.querySelector('.rp-parity').textContent = parityNote(tr.dataset.part);
    });
  }

  function wire(host) {
    host.querySelector('#rigExisting').addEventListener('change', event => {
      const record = state.rigs.find(rig => rig.id === event.target.value);
      if (record) window.CubeForgeRigAssembler.load(record);
      else Object.assign(state, { id: `${state.race_id || 'nowa_rasa'}_${state.gender}_${state.body_type}`, parts: {} });
      render(host);
    });
    host.querySelector('#rigRows').addEventListener('change', event => {
      const row = event.target.closest('tr[data-part]');
      if (!row) return;
      const part = row.dataset.part;
      const cfg = state.parts[part] || { model: '', offset: [0, 0, 0] };
      if (event.target.classList.contains('rp-model')) cfg.model = event.target.value;
      if (event.target.classList.contains('rp-off')) {
        cfg.offset = cfg.offset || [0, 0, 0];
        cfg.offset[Number(event.target.dataset.axis)] = Number(event.target.value) || 0;
      }
      state.parts[part] = cfg;
      repaint(host);
    });
    ['rigRace', 'rigGender', 'rigBody', 'rigScale'].forEach(id => {
      host.querySelector('#' + id).addEventListener('change', event => {
        const map = { rigRace: 'race_id', rigGender: 'gender', rigBody: 'body_type', rigScale: 'scale' };
        const key = map[id];
        state[key] = key === 'scale' ? Number(event.target.value) || 1 : event.target.value;
        state.id = `${state.race_id || 'nowa_rasa'}_${state.gender}_${state.body_type}`;
      });
    });
  }

  /* Zestaw laduje do data.character_rigs - nowa kolekcja obok pozostalych 26. */
  function toRecord() {
    const parts = {};
    for (const part of activeParts()) {
      const cfg = state.parts[part];
      if ((cfg && cfg.model) || ATTACHMENTS.includes(part)) parts[part] = { model: cfg?.model || '', offset: cfg?.offset || [0, 0, 0] };
    }
    return {
      id: state.id, rig_profile: state.profile, race_id: state.race_id,
      gender: state.gender, body_type: state.body_type, scale: state.scale, parts,
    };
  }

  window.CubeForgeRigAssembler = Object.freeze({
    RIG, STOW, ATTACHMENTS, LABELS,
    state,
    bbox, originOf, parityNote, toRecord,
    setModels(models) { state.models = Array.isArray(models) ? models : []; },
    setRigs(rigs) { state.rigs = Array.isArray(rigs) ? rigs : []; },
    load(record) {
      if (!record) return;
      Object.assign(state, {
        id: record.id || state.id, profile: record.rig_profile || 'humanoid',
        race_id: record.race_id || '', gender: record.gender || 'male',
        body_type: record.body_type || 'body_type_1', scale: record.scale || 1,
        parts: JSON.parse(JSON.stringify(record.parts || {})),
      });
    },
    render, repaint, activeParts,
  });
})();
