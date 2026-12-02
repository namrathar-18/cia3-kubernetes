#!/bin/bash
mkdir -p ~/cia3/app && cd ~/cia3
cat > app/index.html <<'CIA_EOF'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>DevOps CIA 3 - Task Manager</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <div class="container">
    <h1 id="appName">DevOps Task Manager</h1>
    <p class="subtitle">Running on Kubernetes</p>
    <div class="badges">
      <span id="envBadge" class="badge">env: not configured</span>
      <span id="verBadge" class="badge">version: n/a</span>
      <span id="hostBadge" class="badge">host: -</span>
    </div>
    <div id="clock" class="clock"></div>
    <div class="input-row">
      <input type="text" id="taskInput" placeholder="Enter a task...">
      <button id="addBtn">Add</button>
    </div>
    <ul id="taskList"></ul>
    <p id="counter" class="counter"></p>
  </div>
  <script src="script.js"></script>
</body>
</html>
CIA_EOF
cat > app/style.css <<'CIA_EOF'
* { box-sizing: border-box; margin: 0; padding: 0; }
body {
  font-family: Arial, sans-serif;
  background: linear-gradient(135deg, #326ce5, #1b2a49);
  min-height: 100vh;
  display: flex;
  justify-content: center;
  align-items: center;
}
.container {
  background: #fff;
  width: 440px;
  padding: 30px;
  border-radius: 12px;
  box-shadow: 0 10px 30px rgba(0,0,0,0.3);
}
h1 { text-align: center; color: #1b2a49; }
.subtitle { text-align: center; color: #326ce5; margin-bottom: 10px; }
.badges { display: flex; gap: 6px; justify-content: center; flex-wrap: wrap; margin-bottom: 10px; }
.badge { background: #e8f0fe; color: #1f4fb3; font-size: 12px; padding: 3px 8px; border-radius: 10px; }
.clock { text-align: center; font-size: 14px; color: #666; margin-bottom: 20px; }
.input-row { display: flex; gap: 10px; }
.input-row input { flex: 1; padding: 10px; border: 1px solid #ccc; border-radius: 6px; }
.input-row button {
  padding: 10px 18px; background: #326ce5; color: #fff;
  border: none; border-radius: 6px; cursor: pointer;
}
.input-row button:hover { background: #1f4fb3; }
ul { list-style: none; margin-top: 20px; }
li {
  display: flex; justify-content: space-between; align-items: center;
  padding: 10px; border-bottom: 1px solid #eee; cursor: pointer;
}
li.done span { text-decoration: line-through; color: #999; }
li button {
  background: #e53935; color: #fff; border: none;
  border-radius: 4px; padding: 4px 10px; cursor: pointer;
}
.counter { margin-top: 15px; text-align: center; color: #555; font-size: 14px; }
CIA_EOF
cat > app/script.js <<'CIA_EOF'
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
CIA_EOF
cat > 01-deployment.yaml <<'CIA_EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: webapp
  labels:
    app: webapp
spec:
  replicas: 2
  selector:
    matchLabels:
      app: webapp
  template:
    metadata:
      labels:
        app: webapp
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: web
          mountPath: /usr/share/nginx/html/index.html
          subPath: index.html
        - name: web
          mountPath: /usr/share/nginx/html/style.css
          subPath: style.css
        - name: web
          mountPath: /usr/share/nginx/html/script.js
          subPath: script.js
      volumes:
      - name: web
        configMap:
          name: web-content
CIA_EOF
cat > 02-service.yaml <<'CIA_EOF'
apiVersion: v1
kind: Service
metadata:
  name: webapp-svc
spec:
  type: NodePort
  selector:
    app: webapp
  ports:
  - port: 80
    targetPort: 80
    nodePort: 30080
CIA_EOF
cat > 03-configmap.yaml <<'CIA_EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
data:
  APP_NAME: "DevOps Task Manager (K8s)"
  APP_ENV: "production"
  APP_VERSION: "1.0"
CIA_EOF
cat > 03-deployment-config.yaml <<'CIA_EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: webapp
  labels:
    app: webapp
spec:
  replicas: 2
  selector:
    matchLabels:
      app: webapp
  template:
    metadata:
      labels:
        app: webapp
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        ports:
        - containerPort: 80
        envFrom:
        - configMapRef:
            name: app-config
        volumeMounts:
        - name: web
          mountPath: /usr/share/nginx/html/index.html
          subPath: index.html
        - name: web
          mountPath: /usr/share/nginx/html/style.css
          subPath: style.css
        - name: web
          mountPath: /usr/share/nginx/html/script.js
          subPath: script.js
        - name: config
          mountPath: /usr/share/nginx/html/config
      volumes:
      - name: web
        configMap:
          name: web-content
      - name: config
        configMap:
          name: app-config
CIA_EOF
cat > 04-secret.yaml <<'CIA_EOF'
apiVersion: v1
kind: Secret
metadata:
  name: app-secret
type: Opaque
stringData:
  DB_USER: "admin"
  DB_PASSWORD: "P@ssw0rd123"
  API_KEY: "abc123xyz789"
CIA_EOF
cat > 04-deployment-secret.yaml <<'CIA_EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: webapp
  labels:
    app: webapp
spec:
  replicas: 2
  selector:
    matchLabels:
      app: webapp
  template:
    metadata:
      labels:
        app: webapp
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        ports:
        - containerPort: 80
        envFrom:
        - configMapRef:
            name: app-config
        - secretRef:
            name: app-secret
        volumeMounts:
        - name: web
          mountPath: /usr/share/nginx/html/index.html
          subPath: index.html
        - name: web
          mountPath: /usr/share/nginx/html/style.css
          subPath: style.css
        - name: web
          mountPath: /usr/share/nginx/html/script.js
          subPath: script.js
        - name: config
          mountPath: /usr/share/nginx/html/config
        - name: secret
          mountPath: /etc/app-secret
          readOnly: true
      volumes:
      - name: web
        configMap:
          name: web-content
      - name: config
        configMap:
          name: app-config
      - name: secret
        secret:
          secretName: app-secret
CIA_EOF
cat > 05-job.yaml <<'CIA_EOF'
apiVersion: batch/v1
kind: Job
metadata:
  name: backup-job
spec:
  backoffLimit: 2
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: backup
        image: busybox
        command: ["sh", "-c", "echo 'Backup started'; sleep 5; echo 'Backup completed successfully at' $(date)"]
CIA_EOF
cat > 06-cronjob.yaml <<'CIA_EOF'
apiVersion: batch/v1
kind: CronJob
metadata:
  name: log-cron
spec:
  schedule: "*/1 * * * *"
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 1
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
          - name: logger
            image: busybox
            command: ["sh", "-c", "echo 'CronJob executed at' $(date)"]
CIA_EOF
cat > README.md <<'CIA_EOF'
# CIA 3 - Kubernetes (Killercoda) - Commands and Screenshots

Folder: ~/cia3   (app/ has index.html, style.css, script.js)

## STEP 0 - Setup
kubectl get nodes
cd ~/cia3 && ls

## TASK 1 - Deployment (4)
kubectl create configmap web-content --from-file=app/index.html --from-file=app/style.css --from-file=app/script.js --dry-run=client -o yaml > 01-web-content.yaml
kubectl apply -f 01-web-content.yaml
kubectl apply -f 01-deployment.yaml
kubectl rollout status deployment/webapp
kubectl get deployment
kubectl get pods -o wide
kubectl describe deployment webapp | head -20
SS1: get deployment + get pods (2/2 Running)
SS2: rollout status "successfully rolled out"

## TASK 2 - Service (3)
kubectl apply -f 02-service.yaml
kubectl get svc webapp-svc
kubectl get endpoints webapp-svc
curl localhost:30080 | head -10
Browser: Killercoda menu (top right) -> Traffic/Ports -> Custom Port 30080 -> Access
SS3: get svc + get endpoints (2 pod IPs)
SS4: curl output
SS5: browser page with the app

## TASK 3 - ConfigMap (3)
kubectl apply -f 03-configmap.yaml
kubectl apply -f 03-deployment-config.yaml
kubectl rollout status deployment/webapp
kubectl get configmap app-config -o yaml
POD=$(kubectl get pod -l app=webapp -o jsonpath='{.items[0].metadata.name}')
kubectl exec $POD -- printenv | grep APP_
kubectl exec $POD -- ls /usr/share/nginx/html/config
kubectl exec $POD -- cat /usr/share/nginx/html/config/APP_NAME; echo
SS6: configmap yaml
SS7: printenv APP_* output
SS8: browser refresh (hard refresh) showing the new title + env/version badges

## TASK 4 - Secret (3)
kubectl apply -f 04-secret.yaml
kubectl apply -f 04-deployment-secret.yaml
kubectl rollout status deployment/webapp
kubectl get secret app-secret
kubectl get secret app-secret -o yaml
POD=$(kubectl get pod -l app=webapp -o jsonpath='{.items[0].metadata.name}')
kubectl exec $POD -- printenv | grep -E "DB_|API_KEY"
kubectl exec $POD -- ls /etc/app-secret
kubectl get secret app-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d; echo
kubectl get deployment webapp -o yaml > 04-deployment-final.yaml
SS9: secret yaml (base64 values)
SS10: printenv DB_/API_KEY output + ls /etc/app-secret
SS11: base64 -d output

## TASK 5 - Job (3)
kubectl apply -f 05-job.yaml
kubectl get jobs -w          (Ctrl+C when COMPLETIONS = 1/1)
kubectl get pods
kubectl logs job/backup-job
kubectl describe job backup-job | grep -E "Pods Statuses|Completions"
SS12: get jobs showing 1/1 Complete
SS13: logs "Backup completed successfully"

## TASK 6 - CronJob (3)
kubectl apply -f 06-cronjob.yaml
kubectl get cronjob
(wait 2-3 minutes)
kubectl get jobs
kubectl get pods
kubectl logs $(kubectl get pods -o name | grep log-cron | tail -1)
SS14: get cronjob
SS15: get jobs showing 2+ log-cron runs
SS16: logs "CronJob executed at ..."

## TASK 7 - Troubleshooting (4)
Break:
kubectl set image deployment/webapp nginx=nginx:wrongtag
sleep 20; kubectl get pods
Diagnose:
kubectl describe pod $(kubectl get pods | grep -E "ErrImage|ImagePull" | head -1 | awk '{print $1}') | tail -15
kubectl get events --sort-by=.metadata.creationTimestamp | tail -10
kubectl rollout history deployment/webapp
Fix:
kubectl rollout undo deployment/webapp
kubectl rollout status deployment/webapp
kubectl get pods
curl localhost:30080 | head -5
SS17: pods in ErrImagePull / ImagePullBackOff
SS18: describe Events "Failed to pull image nginx:wrongtag"
SS19: after fix, pods Running 2/2 + curl works

Examiner-made faults:
ImagePullBackOff -> kubectl describe pod ; kubectl set image deployment/webapp nginx=nginx:alpine
CrashLoopBackOff -> kubectl logs POD --previous ; fix and kubectl apply -f
Service unreachable -> kubectl get endpoints webapp-svc (empty = wrong selector) ; kubectl edit svc webapp-svc
Pending -> kubectl describe pod POD
CreateContainerConfigError -> missing/wrong ConfigMap/Secret name ; create or fix it
Replicas 0 -> kubectl scale deployment webapp --replicas=2

## TASK 8 - Demo and explanation (2)
kubectl get all
kubectl get configmap,secret
kubectl get jobs,cronjob
kubectl get pods -o wide
curl localhost:30080 | head -10
ls ~/cia3
cat 01-deployment.yaml 02-service.yaml 03-configmap.yaml 04-secret.yaml 05-job.yaml 06-cronjob.yaml
SS20: kubectl get all
SS21: get configmap,secret + get jobs,cronjob
SS22: browser with a task added (and the badges visible)

## Explanation (paste in report)
Deployment (webapp): runs 2 nginx:alpine replicas, self-heals, supports rolling update and rollback.
ConfigMap web-content: stores HTML/CSS/JS, mounted into nginx.
Service webapp-svc (NodePort 30080): stable access and load balancing to the pods.
ConfigMap app-config: app settings, injected as env vars and as files under /config.
Secret app-secret: credentials, injected as env vars and mounted at /etc/app-secret (base64 encoded).
Job backup-job: one-time task that runs to completion.
CronJob log-cron: runs every minute on schedule */1 * * * *.
Troubleshooting: wrong image tag caused ImagePullBackOff; found with describe/events; fixed with rollout undo.
CIA_EOF
echo "All files created in ~/cia3"; ls -R ~/cia3
