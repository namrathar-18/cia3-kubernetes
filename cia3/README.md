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
