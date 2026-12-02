const input = document.getElementById("taskInput");
const addBtn = document.getElementById("addBtn");
const list = document.getElementById("taskList");
const counter = document.getElementById("counter");
const clock = document.getElementById("clock");

let tasks = JSON.parse(localStorage.getItem("tasks") || "[]");

function save() { localStorage.setItem("tasks", JSON.stringify(tasks)); }

function render() {
  list.innerHTML = "";
  tasks.forEach((t, i) => {
    const li = document.createElement("li");
    if (t.done) li.classList.add("done");
    const span = document.createElement("span");
    span.textContent = t.text;
    span.addEventListener("click", () => { tasks[i].done = !tasks[i].done; save(); render(); });
    const del = document.createElement("button");
    del.textContent = "X";
    del.addEventListener("click", () => { tasks.splice(i, 1); save(); render(); });
    li.appendChild(span);
    li.appendChild(del);
    list.appendChild(li);
  });
  const pending = tasks.filter(t => !t.done).length;
  counter.textContent = pending + " pending / " + tasks.length + " total";
}

function addTask() {
  const text = input.value.trim();
  if (!text) return;
  tasks.push({ text: text, done: false });
  input.value = "";
  save(); render();
}

addBtn.addEventListener("click", addTask);
input.addEventListener("keypress", e => { if (e.key === "Enter") addTask(); });

setInterval(() => { clock.textContent = new Date().toLocaleString(); }, 1000);
clock.textContent = new Date().toLocaleString();

// Read ConfigMap values mounted at /config/ (available after Task 3)
function loadConfig(key, el, prefix) {
  fetch("config/" + key)
    .then(r => { if (!r.ok) throw new Error("missing"); return r.text(); })
    .then(v => { el.textContent = prefix + v.trim(); })
    .catch(() => {});
}
loadConfig("APP_NAME", document.getElementById("appName"), "");
loadConfig("APP_ENV", document.getElementById("envBadge"), "env: ");
loadConfig("APP_VERSION", document.getElementById("verBadge"), "version: ");
document.getElementById("hostBadge").textContent = "host: " + location.host;

render();
