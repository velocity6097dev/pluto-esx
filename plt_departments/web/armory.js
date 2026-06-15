window.addEventListener('message', function(event) {
    if (event.data.action === "openArmory") {
        setupArmory(event.data);
    }
});

let armoryPendingTake = null;

function setupArmory(data) {
    const container = document.getElementById('armory-container');
    const weaponsList = document.getElementById('armory-weapons-list');
    const itemsList = document.getElementById('armory-items-list');
    
    weaponsList.innerHTML = '';
    itemsList.innerHTML = '';
    
    document.getElementById('armory-dept-name').innerText = data.deptName || window.T("dept_armory_header");
    
    data.weapons.forEach(weapon => {
        const weaponEl = document.createElement('div');
        weaponEl.className = 'armory-item';
        
        let icon = 'fas fa-gun';
        if (weapon.name.includes('pistol')) icon = 'fas fa-gun';
        else if (weapon.name.includes('rifle')) icon = 'fas fa-rifle';
        else if (weapon.name.includes('shotgun')) icon = 'fas fa-bullseye';
        else if (weapon.name.includes('smg')) icon = 'fas fa-gun';
        else if (weapon.name.includes('stungun')) icon = 'fas fa-bolt';

        weaponEl.innerHTML = `
            <div class="armory-item-icon">
                <i class="${icon}"></i>
            </div>
            <div class="armory-item-info">
                <span class="armory-item-label">${weapon.label}</span>
                <span class="armory-item-category">${weapon.category}</span>
            </div>
            <button class="armory-item-btn" onclick="openTakeQuantityModal('${weapon.name}', 'weapon', ${Number.isFinite(Number(weapon.limit)) ? Number(weapon.limit) : 0}, '${(weapon.label || weapon.name).replace(/'/g, "\\'")}')">
                ${window.T('take')}
            </button>
        `;
        weaponsList.appendChild(weaponEl);
    });

    data.items.forEach(item => {
        const itemEl = document.createElement('div');
        itemEl.className = 'armory-item';
        
        let icon = 'fas fa-box';
        if (item.name.includes('radio')) icon = 'fas fa-walkie-talkie';
        else if (item.name.includes('handcuffs')) icon = 'fas fa-hands-bound';
        else if (item.name.includes('armor')) icon = 'fas fa-shield-halved';

        itemEl.innerHTML = `
            <div class="armory-item-icon">
                <i class="${icon}"></i>
            </div>
            <div class="armory-item-info">
                <span class="armory-item-label">${item.label}</span>
                <span class="armory-item-category">${item.category}</span>
            </div>
            <button class="armory-item-btn" onclick="openTakeQuantityModal('${item.name}', 'item', ${Number.isFinite(Number(item.limit)) ? Number(item.limit) : 0}, '${(item.label || item.name).replace(/'/g, "\\'")}')">
                ${window.T('take')}
            </button>
        `;
        itemsList.appendChild(itemEl);
    });

    container.classList.remove('hidden');
    applyTranslations(container);
}

function closeArmory() {
    closeTakeQuantityModal();
    document.getElementById('armory-container').classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/closeArmory`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
}

function ensureTakeModal() {
    let modal = document.getElementById('armory-take-modal');
    if (modal) return modal;

    modal = document.createElement('div');
    modal.id = 'armory-take-modal';
    modal.className = 'armory-take-modal hidden';
    modal.innerHTML = `
        <div class="armory-take-card">
            <div class="armory-take-title">SELECT QUANTITY</div>
            <div class="armory-take-item" id="armory-take-item-name">ITEM</div>
            <div class="armory-take-range" id="armory-take-range">Allowed: 1+</div>
            <input id="armory-take-input" class="armory-take-input" type="number" min="1" value="1" />
            <div class="armory-take-actions">
                <button class="armory-take-btn cancel" onclick="closeTakeQuantityModal()">${window.T ? window.T('cancel') : 'CANCEL'}</button>
                <button class="armory-take-btn confirm" onclick="confirmTakeQuantity()">${window.T ? window.T('take') : 'TAKE'}</button>
            </div>
        </div>
    `;
    document.getElementById('armory-container').appendChild(modal);
    return modal;
}

function openTakeQuantityModal(name, type, limit, label) {
    const parsedLimit = Number(limit) || 0;
    armoryPendingTake = {
        name: name,
        type: type,
        limit: parsedLimit
    };

    const modal = ensureTakeModal();
    const itemNameEl = document.getElementById('armory-take-item-name');
    const rangeEl = document.getElementById('armory-take-range');
    const inputEl = document.getElementById('armory-take-input');

    itemNameEl.textContent = (label || name || 'ITEM').toUpperCase();
    rangeEl.textContent = parsedLimit > 0 ? `Allowed: 1-${parsedLimit}` : 'Allowed: 1+';
    inputEl.value = '1';
    inputEl.min = '1';
    if (parsedLimit > 0) {
        inputEl.max = String(parsedLimit);
    } else {
        inputEl.removeAttribute('max');
    }

    modal.classList.remove('hidden');
    setTimeout(() => inputEl.focus(), 0);
}

function closeTakeQuantityModal() {
    const modal = document.getElementById('armory-take-modal');
    if (modal) modal.classList.add('hidden');
    armoryPendingTake = null;
}

function confirmTakeQuantity() {
    if (!armoryPendingTake) return;

    const inputEl = document.getElementById('armory-take-input');
    const quantity = parseInt(inputEl ? inputEl.value : '1', 10);
    if (!Number.isInteger(quantity) || quantity < 1) return;
    if (armoryPendingTake.limit > 0 && quantity > armoryPendingTake.limit) return;

    fetch(`https://${GetParentResourceName()}/takeArmoryItem`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
            name: armoryPendingTake.name,
            type: armoryPendingTake.type,
            quantity: quantity
        })
    });

    closeTakeQuantityModal();
}

// ESC Key handling
window.addEventListener('keydown', function(event) {
    if (event.key === 'Escape') {
        const takeModal = document.getElementById('armory-take-modal');
        if (takeModal && !takeModal.classList.contains('hidden')) {
            closeTakeQuantityModal();
            return;
        }
        const container = document.getElementById('armory-container');
        if (!container.classList.contains('hidden')) {
            closeArmory();
        }
    }
});

