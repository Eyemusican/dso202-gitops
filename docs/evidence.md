<!--
=============================================================================
File        : docs/evidence.md
Assignment  : DSO202 Assignment 4
Descriptor  : Section 9 - evidence convention
Purpose     : Command output for every task, one section per task. Each item
              shows the command I ran and its output. Screenshots are in
              docs/screenshots/.
=============================================================================
-->

# DSO202 Assignment 4: Evidence

All evidence is the real output from my laptop (Windows 11, WSL2 Ubuntu, Docker Desktop). Each section shows the command, its output, and the matching screenshot.

---

## Task 1: Repository, Chart Contract and Cluster

### 1.1 Tool check (section 3.2)

```bash
docker version --format '{{.Server.Version}}'
kind version
kubectl version --client
helm version --short
git --version
argocd version --client
kubeseal --version
helm repo add sealed-secrets https://bitnami.github.io/sealed-secrets
helm repo update
helm search repo sealed-secrets/sealed-secrets --versions | head -5
```

```text
29.1.3
kind v0.32.0 go1.26.3 linux/amd64
Client Version: v1.36.0
Kustomize Version: v5.8.1
v4.3.0+gbec5b06
git version 2.43.0
argocd: v3.5.6+c2b1e30
  BuildDate: 2026-10-20T19:01:52Z
  GitCommit: c2b1e3017e2cec86b122172e861dcd026453ae44
  GitTreeState: clean
  GoVersion: go1.26.10
  Compiler: gc
  Platform: linux/amd64
kubeseal version: 0.40.0
"sealed-secrets" has been added to your repositories
Hang tight while we grab the latest from your chart repositories...
...Successfully got an update from the "sealed-secrets" chart repository
...Successfully got an update from the "podinfo" chart repository
...Successfully got an update from the "argo" chart repository
Update Complete. ⎈Happy Helming!⎈
NAME                            CHART VERSION   APP VERSION     DESCRIPTION
sealed-secrets/sealed-secrets   2.22.0          0.41.2          Helm chart for the sealed-secrets controller.
sealed-secrets/sealed-secrets   2.21.0          0.41.2          Helm chart for the sealed-secrets controller.
sealed-secrets/sealed-secrets   2.20.0          0.40.0          Helm chart for the sealed-secrets controller.
sealed-secrets/sealed-secrets   2.19.3          0.39.1          Helm chart for the sealed-secrets controller.
```

The `argocd` and `kubeseal` CLIs were not installed at first, so I installed them from their official release pages at the pinned versions (v3.5.6 and v0.40.0). Chart 2.20.0 with controller 0.40.0 is in the list, so the pinned version is available. Newer charts exist, but I stayed on the pinned version.

![Tool check](screenshots/task1-01-tool-check.png)

### 1.2 Checking the tutor's images (section 8)

```bash
for img in dso202-frontend:1.0 dso202-frontend:1.1 dso202-backend:1.0 dso202-backend:1.1 dso202-db:1.0; do
  echo "== sarojsanyasi/$img"
  docker manifest inspect sarojsanyasi/$img 2>&1 | grep -E '"architecture"|no such manifest|error' | sort -u
done
docker images | grep dso202
```

```text
== sarojsanyasi/dso202-frontend:1.0
            "architecture": "arm64",
            "architecture": "unknown",
== sarojsanyasi/dso202-frontend:1.1
no such manifest: docker.io/sarojsanyasi/dso202-frontend:1.1
== sarojsanyasi/dso202-backend:1.0
            "architecture": "arm64",
            "architecture": "unknown",
== sarojsanyasi/dso202-backend:1.1
no such manifest: docker.io/sarojsanyasi/dso202-backend:1.1
== sarojsanyasi/dso202-db:1.0
            "architecture": "arm64",
            "architecture": "unknown",
sarojsanyasi/dso202-backend:1.0     f33c3d8cfe81   238MB   58.6MB
sarojsanyasi/dso202-db:1.0          47307c628300   423MB    117MB
sarojsanyasi/dso202-frontend:1.0    c6e7d50ab698   112MB   28.8MB
```

The published `1.0` images are built for arm64 only, and my laptop is amd64, so they cannot run here. As in Assignments 1 to 3, I use my own amd64 builds of the same `1.0` images, made from the Assignment 1 source code and loaded into the kind nodes. The `1.1` tags needed in Task 7 are not published under this account, which affects Task 7 and is dealt with there.

![Tutor image check](screenshots/task1-02-image-check.png)

### 1.3 Repository layout and copied files (Task 1, steps 1 to 3)

I created the public repository `dso202-gitops` and committed `.gitignore` (Listing 1) as the very first commit, before any other file. Then I made the section 7 layout and copied in:

- the Assignment 3 Helm chart, to `charts/tasktracker/`
- the Assignment 2 ResourceQuota and LimitRange, to `platform/dev/quota-and-limits.yaml` and `platform/staging/quota-and-limits.yaml`, with the namespace changed to `dso202-dev` and `dso202-staging`
- the Practical 1 kind configuration, to `cluster/kind-cluster.yaml`, with the cluster name changed to `dso202-gitops`

In Assignment 2 I did not do the optional RBAC part, so there was no Role or RoleBinding to copy. That file is handled in Task 4.

```bash
git log --oneline --reverse
```

```text
942f409 Adding gitignore
b140427 Adding chart and cluster files
4504a81 Updating chart
6a961ed Updating chart templates
7993d8d Updating chart templates
6351245 Adding environment values
```

![Files copied](screenshots/task1-03-files-copied.png)

### 1.4 Chart contract (Task 1, step 4)

| # | Requirement | Where it is satisfied (file and key) |
| --- | --- | --- |
| C1 | Image repository and tag are values for each tier | `charts/tasktracker/values.yaml`: `database.image`, `backend.image`, `frontend.image` (`repository`, `tag`). Each `*-deployment.yaml` builds the image from `.Values.<tier>.image.repository` and `.Values.<tier>.image.tag`. The tags `1.0` are set in `environments/<env>/values.yaml` |
| C2 | Per tier configuration from values | `values.yaml`: `config` (rendered into `templates/configmap.yaml`) and `<tier>.extraEnv` (rendered into the `env` list of each `*-deployment.yaml`). A new backend variable only needs `backend.extraEnv` in a values file |
| C3 | No Secret rendered; Secret name is `existingSecret` | `templates/secret.yaml` removed. `values.yaml`: `existingSecret` (no default); `environments/<env>/values.yaml`: `existingSecret: tasktracker-credentials`. The `secretKeyRef` names come from `tasktracker.existingSecret` in `templates/_helpers.tpl` |
| C4 | Readiness probes on all three tiers | `db-deployment.yaml`: `readinessProbe.exec` (`pg_isready`); `backend-deployment.yaml`: `readinessProbe.httpGet` `/api/status` port 8080; `frontend-deployment.yaml`: `readinessProbe.httpGet` `/` port 8080 |
| C5 | Sync waves: database "0", backend "1", frontend "2" | `metadata.annotations.argocd.argoproj.io/sync-wave` in `db-deployment.yaml`, `db-service.yaml`, `db-pvc.yaml` ("0"); `backend-deployment.yaml`, `backend-service.yaml` ("1"); `frontend-deployment.yaml`, `frontend-service.yaml` ("2") |
| C6 | `progressDeadlineSeconds: 120` | `spec.progressDeadlineSeconds` in `backend-deployment.yaml` and `frontend-deployment.yaml` |
| C7 | Requests and limits on every container | `values.yaml`: `<tier>.resources` with `requests` and `limits`, rendered by `resources:` in each `*-deployment.yaml`; the schema requires both |
| C8 | No Namespace, ResourceQuota, LimitRange, Role or RoleBinding | `templates/quota.yaml` removed; quota and limits now live in `platform/<env>/quota-and-limits.yaml`. The kind list in 1.5 shows none of them |
| C9 | Any Ingress disabled by default | The chart has no Ingress template |
| C10 | Frontend Service is NodePort, port is a value | `frontend-service.yaml`: `spec.type` from `frontend.service.type` (schema allows only `NodePort`), `nodePort` from `frontend.service.nodePort`: 30080 in `environments/dev/values.yaml`, 30081 in `environments/staging/values.yaml` |
| C11 | `helm lint` clean, `helm template` works for both environments | See 1.5 |

Other changes I made to the Assignment 3 chart, and why:

- The chart name changed from `task-tracker` to `tasktracker`, so it matches the directory `charts/tasktracker`.
- `templates/tests/test-connection.yaml` (the `helm test` Pod) was removed. `helm template` renders it as a `Pod`, which the `dso202` project whitelist does not allow. The PostSync smoke test Job from Listing 13 (Task 5) does the same check instead.
- `templates/NOTES.txt` was removed, because only `helm install` prints it and Argo CD never uses it.
- `values.schema.json` was updated to match: `secret`, `quota` and `limitRange` were removed, and `existingSecret` and `extraEnv` were added. The image pull policy `Always` is no longer allowed (section 13).
- Every file now starts with a comment header in the style of the listings.

### 1.5 Lint and rendered kinds (Task 1, step 6)

```bash
helm lint charts/tasktracker -f environments/dev/values.yaml
helm lint charts/tasktracker -f environments/staging/values.yaml
helm template tasktracker charts/tasktracker -f environments/dev/values.yaml | grep '^kind:' | sort | uniq -c
```

```text
==> Linting charts/tasktracker
[INFO] Chart.yaml: icon is recommended

1 chart(s) linted, 0 chart(s) failed
==> Linting charts/tasktracker
[INFO] Chart.yaml: icon is recommended

1 chart(s) linted, 0 chart(s) failed
      1 kind: ConfigMap
      3 kind: Deployment
      1 kind: PersistentVolumeClaim
      3 kind: Service
```

Both environments lint with no errors (the icon line is only information). The chart renders four kinds: ConfigMap, Deployment, PersistentVolumeClaim and Service. This list is used again in Task 3.

![helm lint and kinds](screenshots/task1-04-helm-lint-kinds.png)

### 1.6 New kind cluster (Task 1, step 7)

#### Problem: port 30080 already in use

My first attempt failed with the failure mode the brief describes:

```bash
kind get clusters
kind delete cluster --name dso202
kind create cluster --name dso202-gitops --config cluster/kind-cluster.yaml
```

```text
No kind clusters found.
Deleting cluster "dso202" ...
Creating cluster "dso202-gitops" ...
 ✓ Ensuring node image (kindest/node:v1.36.1) 🖼
 ✗ Preparing nodes 📦 📦 📦
...
docker: Error response from daemon: ports are not available: exposing port TCP 127.0.0.1:30080 -> 127.0.0.1:0: listen tcp4 127.0.0.1:30080: bind: Only one usage of each socket address (protocol/network address/port) is normally permitted.
```

![Port 30080 error](screenshots/task1-05-port-30080-error.png)

`kind` said there were no clusters, but something still held port 30080. In Windows PowerShell I found the owner of the port:

```powershell
Get-NetTCPConnection -LocalPort 30080 | Select-Object LocalAddress, LocalPort, State, OwningProcess
Get-Process -Id (Get-NetTCPConnection -LocalPort 30080).OwningProcess | Select-Object Id, ProcessName, Path
```

```text
LocalAddress LocalPort  State OwningProcess
------------ ---------  ----- -------------
127.0.0.1        30080 Listen         17180

   Id ProcessName Path
   -- ----------- ----
17180 wslrelay    C:\Program Files\WSL\wslrelay.exe
```

![Port owner on Windows](screenshots/task1-06-port-owner-wslrelay.png)

`wslrelay` only forwards a port from inside WSL to Windows, so I looked inside Ubuntu:

```bash
sudo ss -ltnp | grep 30080
ps -o pid,cmd -C dockerd
```

```text
LISTEN 0      4096        127.0.0.1:30080      0.0.0.0:*    users:(("docker-proxy",pid=1016,fd=7))
  PID CMD
  319 /usr/bin/dockerd -H fd:// --containerd=/run/containerd/containerd.sock
```

![Port owner in WSL](screenshots/task1-07-port-owner-docker-proxy.png)

The cause was two Docker engines on one laptop. Earlier in the semester I had installed Docker inside Ubuntu, and the old `dso202` cluster ran on that engine. Later Docker Desktop took over `/var/run/docker.sock`, so my `docker` and `kind` commands talked to Docker Desktop, which had no clusters, while the old engine kept running the old cluster and kept port 30080. That is why `kind delete cluster --name dso202` found nothing to delete.

#### Fix

I stopped and disabled the old engine inside Ubuntu, so that only Docker Desktop is used from now on:

```bash
sudo systemctl disable --now docker.service docker.socket
sudo ss -ltnp | grep 30080 || echo "port 30080 is free"
docker info --format '{{.Name}} | {{.OperatingSystem}}'
```

```text
Removed "/etc/systemd/system/multi-user.target.wants/docker.service".
Removed "/etc/systemd/system/sockets.target.wants/docker.socket".
Disabling 'docker.service', but its triggering units are still active:
docker.socket
port 30080 is free
docker-desktop | Docker Desktop
```

![Port freed](screenshots/task1-08-port-freed.png)

#### Cluster created

```bash
kind get clusters
kind create cluster --name dso202-gitops --config cluster/kind-cluster.yaml
```

```text
No kind clusters found.
Creating cluster "dso202-gitops" ...
 ✓ Ensuring node image (kindest/node:v1.36.1) 🖼
 ✓ Preparing nodes 📦 📦 📦
 ✓ Writing configuration 📜
 ✓ Starting control-plane 🕹️
 ✓ Installing CNI 🔌
 ✓ Installing StorageClass 💾
 ✓ Joining worker nodes 🚜
Set kubectl context to "kind-dso202-gitops"
```

![Cluster created](screenshots/task1-09-cluster-created.png)

```bash
kubectl wait --for=condition=Ready nodes --all --timeout=120s
kubectl config current-context
kubectl get nodes
docker ps --filter name=dso202-gitops --format '{{.Names}}   {{.Ports}}'
```

```text
node/control-plane condition met
node/worker-node-1 condition met
node/worker-node-2 condition met
kind-dso202-gitops
NAME            STATUS   ROLES           AGE   VERSION
control-plane   Ready    control-plane   71s   v1.36.1
worker-node-1   Ready    <none>          58s   v1.36.1
worker-node-2   Ready    <none>          58s   v1.36.1
dso202-gitops-control-plane   127.0.0.1:30080->30080/tcp, 127.0.0.1:37043->6443/tcp
dso202-gitops-worker
dso202-gitops-worker2
```

The context is `kind-dso202-gitops`, all three nodes are `Ready`, and host port 30080 is mapped on the control plane node, as step 7 requires.

![Nodes ready and port mapping](screenshots/task1-10-nodes-ready.png)

---

## Task 2: Install Argo CD Declaratively

### 2.1 Bootstrap files (Task 2, step 1)

I created `bootstrap/argocd/` with Listings 2 to 5 exactly as given in the brief: the `argocd` namespace, the Kustomization pinned to the `v3.5.6` install manifest, the `argocd-cm` patch (60 second polling with 10 second jitter, the `reviewer` account, and the Application health check) and the `argocd-rbac-cm` patch (read access to the `dso202` project only, with the logs rule still commented out).

### 2.2 Render check without applying (Task 2, step 2)

```bash
kubectl kustomize bootstrap/argocd | grep -E '^kind: (Deployment|StatefulSet)$' | sort | uniq -c
kubectl kustomize bootstrap/argocd | grep 'image:' | sort -u
```

```text
      6 kind: Deployment
      1 kind: StatefulSet
        image: ghcr.io/dexidp/dex:v2.45.1
        image: public.ecr.aws/docker/library/redis:8.2.3-alpine
        image: quay.io/argoproj/argocd:v3.5.6
```

The render has 6 Deployments and 1 StatefulSet, and the three images come from ghcr.io, public.ecr.aws and quay.io (Argo CD at `v3.5.6`). None comes from Docker Hub.

![Render check](screenshots/task2-01-render-check.png)

### 2.3 Server side apply (Task 2, step 3)

```bash
kubectl apply -k bootstrap/argocd --server-side --force-conflicts
```

```text
namespace/argocd serverside-applied
customresourcedefinition.apiextensions.k8s.io/applications.argoproj.io serverside-applied
customresourcedefinition.apiextensions.k8s.io/applicationsets.argoproj.io serverside-applied
customresourcedefinition.apiextensions.k8s.io/appprojects.argoproj.io serverside-applied
serviceaccount/argocd-application-controller serverside-applied
serviceaccount/argocd-applicationset-controller serverside-applied
serviceaccount/argocd-dex-server serverside-applied
serviceaccount/argocd-notifications-controller serverside-applied
serviceaccount/argocd-redis serverside-applied
serviceaccount/argocd-repo-server serverside-applied
serviceaccount/argocd-server serverside-applied
role.rbac.authorization.k8s.io/argocd-application-controller serverside-applied
role.rbac.authorization.k8s.io/argocd-applicationset-controller serverside-applied
role.rbac.authorization.k8s.io/argocd-dex-server serverside-applied
role.rbac.authorization.k8s.io/argocd-notifications-controller serverside-applied
role.rbac.authorization.k8s.io/argocd-redis serverside-applied
role.rbac.authorization.k8s.io/argocd-server serverside-applied
clusterrole.rbac.authorization.k8s.io/argocd-application-controller serverside-applied
clusterrole.rbac.authorization.k8s.io/argocd-applicationset-controller serverside-applied
clusterrole.rbac.authorization.k8s.io/argocd-server serverside-applied
rolebinding.rbac.authorization.k8s.io/argocd-application-controller serverside-applied
rolebinding.rbac.authorization.k8s.io/argocd-applicationset-controller serverside-applied
rolebinding.rbac.authorization.k8s.io/argocd-dex-server serverside-applied
rolebinding.rbac.authorization.k8s.io/argocd-notifications-controller serverside-applied
rolebinding.rbac.authorization.k8s.io/argocd-redis serverside-applied
rolebinding.rbac.authorization.k8s.io/argocd-server serverside-applied
clusterrolebinding.rbac.authorization.k8s.io/argocd-application-controller serverside-applied
clusterrolebinding.rbac.authorization.k8s.io/argocd-applicationset-controller serverside-applied
clusterrolebinding.rbac.authorization.k8s.io/argocd-server serverside-applied
configmap/argocd-cm serverside-applied
configmap/argocd-cmd-params-cm serverside-applied
configmap/argocd-gpg-keys-cm serverside-applied
configmap/argocd-notifications-cm serverside-applied
configmap/argocd-rbac-cm serverside-applied
configmap/argocd-ssh-known-hosts-cm serverside-applied
configmap/argocd-tls-certs-cm serverside-applied
secret/argocd-notifications-secret serverside-applied
secret/argocd-secret serverside-applied
service/argocd-applicationset-controller serverside-applied
service/argocd-dex-server serverside-applied
service/argocd-metrics serverside-applied
service/argocd-notifications-controller-metrics serverside-applied
service/argocd-redis serverside-applied
service/argocd-repo-server serverside-applied
service/argocd-server serverside-applied
service/argocd-server-metrics serverside-applied
deployment.apps/argocd-applicationset-controller serverside-applied
deployment.apps/argocd-dex-server serverside-applied
deployment.apps/argocd-notifications-controller serverside-applied
deployment.apps/argocd-redis serverside-applied
deployment.apps/argocd-repo-server serverside-applied
deployment.apps/argocd-server serverside-applied
statefulset.apps/argocd-application-controller serverside-applied
networkpolicy.networking.k8s.io/argocd-application-controller-network-policy serverside-applied
networkpolicy.networking.k8s.io/argocd-applicationset-controller-network-policy serverside-applied
networkpolicy.networking.k8s.io/argocd-dex-server-network-policy serverside-applied
networkpolicy.networking.k8s.io/argocd-notifications-controller-network-policy serverside-applied
networkpolicy.networking.k8s.io/argocd-redis-network-policy serverside-applied
networkpolicy.networking.k8s.io/argocd-repo-server-network-policy serverside-applied
networkpolicy.networking.k8s.io/argocd-server-network-policy serverside-applied
```

I used server side apply from the start. The ApplicationSet CRD is larger than the 262144 byte annotation limit that ordinary client side apply writes, so a plain `kubectl apply -k` fails with `metadata.annotations: Too long` (I met this error in Practical 4). With `--server-side` all three CRDs were applied with no errors.

![Server side apply](screenshots/task2-02-apply-server-side.png)

### 2.4 Pods and CRDs (Task 2, step 4)

```bash
kubectl wait --for=condition=Available deployment --all -n argocd --timeout=300s
kubectl rollout status statefulset/argocd-application-controller -n argocd --timeout=300s
kubectl get pods -n argocd
kubectl get crd | grep argoproj.io
```

```text
deployment.apps/argocd-applicationset-controller condition met
deployment.apps/argocd-dex-server condition met
deployment.apps/argocd-notifications-controller condition met
deployment.apps/argocd-redis condition met
deployment.apps/argocd-repo-server condition met
deployment.apps/argocd-server condition met
partitioned roll out complete: 1 new pods have been updated...
NAME                                                READY   STATUS    RESTARTS   AGE
argocd-application-controller-0                     1/1     Running   0          92s
argocd-applicationset-controller-58bb5c7479-tv4fn   1/1     Running   0          92s
argocd-dex-server-dd6b85d9c-r8kwf                   1/1     Running   0          92s
argocd-notifications-controller-6b85c65458-9t4nq    1/1     Running   0          92s
argocd-redis-869b85489d-fjcnz                       1/1     Running   0          92s
argocd-repo-server-5bf66565cd-pz9bn                 1/1     Running   0          92s
argocd-server-7474bb8f76-72pqj                      1/1     Running   0          92s
applications.argoproj.io      2026-11-27T21:59:45Z
applicationsets.argoproj.io   2026-11-27T21:59:45Z
appprojects.argoproj.io       2026-11-27T21:59:46Z
```

All seven Pods are `Running` with no restarts, and the three CRDs `applications`, `applicationsets` and `appprojects` exist.

![Pods and CRDs](screenshots/task2-03-pods-crds.png)

### 2.5 Sign in (Task 2, step 5)

In a second terminal I started the port forward and left it running:

```bash
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

```text
Forwarding from 127.0.0.1:8080 -> 8080
Forwarding from [::1]:8080 -> 8080
```

My first `argocd login` failed with `Invalid username or password`, because the password I pasted into the hidden prompt did not go through correctly. I signed in again and passed the initial password straight from the cluster, so it never appears on screen or in my shell history:

```bash
argocd login localhost:8080 --username admin --insecure \
  --password "$(argocd admin initial-password -n argocd | head -1)"
```

```text
'admin:login' logged in successfully
Context 'localhost:8080' updated
```

![CLI login](screenshots/task2-04-cli-login.png)

Then I opened `https://localhost:8080` in the browser, accepted the self signed certificate warning and signed in as `admin`. The UI shows Argo CD v3.5.6 with no applications yet, which is expected before Task 3.

![Argo CD UI after sign in](screenshots/task2-05-argocd-ui.png)

### 2.6 Local settings applied (Task 2, step 6)

```bash
kubectl get configmap argocd-cm -n argocd -o yaml | grep -E 'timeout.reconciliation|accounts.reviewer'
argocd version
```

```text
  accounts.reviewer: login
  timeout.reconciliation: 60s
  timeout.reconciliation.jitter: 10s
argocd: v3.5.6+c2b1e30
  BuildDate: 2026-10-20T19:01:52Z
  GitCommit: c2b1e3017e2cec86b122172e861dcd026453ae44
  GitTreeState: clean
  GoVersion: go1.26.10
  Compiler: gc
  Platform: linux/amd64
argocd-server: v3.5.6
  BuildDate: 2026-10-20T18:33:20Z
  GitCommit: c2b1e3017e2cec86b122172e861dcd026453ae44
  GitTreeState: clean
  GitTag: v3.5.6
  GoVersion: go1.26.10
  Compiler: gc
  Platform: linux/amd64
  Kustomize Version: v5.8.1 2026-02-09T16:15:27Z
  Helm Version: v4.2.1+gd591a19
  Kubectl Version: v0.36.1
  Jsonnet Version: v0.22.0
```

The `argocd-cm` patch from Listing 4 is live (60 second polling, 10 second jitter, `reviewer` account), and the CLI and the server are both `v3.5.6`, as pinned in section 3.1.

![Settings and version](screenshots/task2-06-settings-version.png)

---

## Task 3: AppProjects and the Root Application

### 3.1 Whitelist check (Task 3, step 1)

I compared the kinds the chart renders (Task 1, section 1.5) and the smoke test Job from Task 5 with the whitelist in Listing 8:

| Kind | Rendered by the chart | In Listing 8 | What I did |
| --- | --- | --- | --- |
| Deployment | yes | yes | kept |
| Service | yes | yes | kept |
| ConfigMap | yes | yes | kept |
| Job | yes (smoke test hook, Task 5) | yes | kept |
| PersistentVolumeClaim | yes (`db-pvc`) | no | added, with a one line comment |
| StatefulSet | no | yes | removed |
| ServiceAccount | no | yes | removed |

The brief says the whitelist must name exactly the kinds the chart renders, so I added PersistentVolumeClaim (my Assignment 3 chart runs PostgreSQL as a Deployment with a separate PVC) and removed StatefulSet and ServiceAccount, which this chart never renders. Namespace, ResourceQuota, LimitRange, Role, RoleBinding and SealedSecret are not in the list, as the brief requires.

### 3.2 Bootstrap files (Task 3, steps 2 and 3)

I created `bootstrap/root/platform-project.yaml` (Listing 6), `bootstrap/root/root-app.yaml` (Listing 7) and `argocd/projects/dso202.yaml` (Listing 8 with the whitelist above), with `<github-username>` replaced by `Eyemusican`. The repository URL is written as `https://github.com/Eyemusican/dso202-gitops.git` in all three. I committed and pushed to `main` first, because the root reads `argocd/` from GitHub.

### 3.3 Applying the bootstrap layer (Task 3, step 4)

```bash
kubectl apply -f bootstrap/root
```

```text
appproject.argoproj.io/platform created
Warning: metadata.finalizers: "resources-finalizer.argocd.argoproj.io": prefer a domain-qualified finalizer name including a path (/) to avoid accidental conflicts with other finalizer writers
application.argoproj.io/root created
```

The warning is only a naming suggestion from Kubernetes for finalizers without a `/`. The finalizer name is the one Argo CD itself uses, so I left Listing 7 unchanged. This was the last AppProject or Application I created by hand.

![Apply root](screenshots/task3-01-apply-root.png)

### 3.4 Result (Task 3, step 5)

```bash
kubectl get appproject,application -n argocd
argocd app get root
argocd proj get dso202
```

```text
NAME                              AGE
appproject.argoproj.io/default    8m28s
appproject.argoproj.io/dso202     32s
appproject.argoproj.io/platform   38s

NAME                           SYNC STATUS   HEALTH STATUS
application.argoproj.io/root   Synced        Healthy
Name:               argocd/root
Project:            platform
Server:             https://kubernetes.default.svc
Namespace:          argocd
URL:                https://localhost:8080/applications/root
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Path:             argocd
SyncWindow:         Sync Allowed
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (7041034)
Health Status:      Healthy

GROUP        KIND        NAMESPACE  NAME    STATUS  HEALTH  HOOK  MESSAGE
argoproj.io  AppProject  argocd     dso202  Synced                appproject.argoproj.io/dso202 created
Name:                        dso202
Description:                 Task Tracker workloads for the dev and staging environments
Destinations:                https://kubernetes.default.svc,dso202-dev
                             https://kubernetes.default.svc,dso202-staging
Repositories:                https://github.com/Eyemusican/dso202-gitops.git
Source Namespaces:           <none>
Scoped Repositories:         <none>
Allowed Cluster Resources:   <none>
Scoped Clusters:             <none>
Denied Namespaced Resources: <none>
Signature keys:              <none>
Orphaned Resources:          disabled
```

The three AppProjects `default`, `platform` and `dso202` exist, and `root` is `Synced` and `Healthy` at my latest commit `7041034`. The `dso202` project appears in the resource list of `root` with the message `appproject.argoproj.io/dso202 created`, which shows it was created by the root from Git and not by me. The project only allows my repository, only the `dso202-dev` and `dso202-staging` namespaces, and no cluster scoped kinds.

![Root synced and healthy](screenshots/task3-02-root-synced.png)

![Root resource tree](screenshots/task3-03-root-tree-ui.png)

### 3.5 Final whitelist in the cluster

```bash
kubectl get appproject dso202 -n argocd -o jsonpath='{range .spec.namespaceResourceWhitelist[*]}{.group}{"/"}{.kind}{"\n"}{end}'
```

```text
apps/Deployment
/Service
/ConfigMap
/PersistentVolumeClaim
batch/Job
```

An empty group means the core API group (`v1`).

![Whitelist](screenshots/task3-04-whitelist.png)

### 3.6 Q1

**Why is the `platform` project applied by hand while `dso202` is created by the root Application, and which risk arises if `dso202` is allowed to deploy into the `argocd` namespace?**

The root Application belongs to the `platform` project. Argo CD will not create an Application if its project does not exist yet. So `platform` must exist before the root, and the root cannot create its own project. That is why I apply `platform` by hand, once, during bootstrap. It is also the administrator level project: it allows every cluster scoped kind, and it is the only project that may target `argocd`. So it is safer if only a person can change it on purpose, and not any merge to `main`. The `dso202` project is just a normal boundary for the workloads. It is a file in `argocd/projects/`, the root creates it in wave `-3`, and every change to it goes through Git like everything else.

Application and AppProject objects live in the `argocd` namespace. So if `dso202` could deploy into `argocd`, the chart could include one of these objects. One commit to the chart could then create an Application in the `platform` project, or a new project that allows every kind and every namespace. The workload project would break out of its own limits and get administrator rights over the whole cluster. This is why the Argo CD documentation treats write access to the `argocd` namespace as administrator capability.

---

## Task 4: Platform Layer and Sealed Secrets

### 4.1 Controller installed through Git (Task 4, step 1)

I added `argocd/applications/sealed-secrets.yaml` (Listing 9, unchanged), committed and pushed it. I did not apply it. The root Application found the new file and created the child Application, which installed chart `2.20.0` from the Sealed Secrets Helm repository.

```bash
git add argocd/applications/sealed-secrets.yaml
git commit -q -m "Adding sealed secrets app"
git push -q
git log --oneline -1
argocd app get root --refresh > /dev/null
```

```text
1d3624e (HEAD -> main, origin/main) Adding sealed secrets app
```

![Sealed Secrets added through Git](screenshots/task4-01-sealed-secrets-commit.png)

```bash
kubectl get applications -n argocd
kubectl get pods -n sealed-secrets
kubectl get crd sealedsecrets.bitnami.com
```

```text
NAME             SYNC STATUS   HEALTH STATUS
root             Synced        Healthy
sealed-secrets   Synced        Healthy
NAME                                        READY   STATUS    RESTARTS   AGE
sealed-secrets-controller-8b5ffdf69-wpck4   1/1     Running   0          52s
NAME                        CREATED AT
sealedsecrets.bitnami.com   2026-11-27T22:13:45Z
```

![Controller running](screenshots/task4-02-controller-running.png)

### 4.2 Sealing key backup (Task 4, step 2)

Before sealing anything I backed up the controller's key outside the repository, with permission 600:

```bash
mkdir -p ../dso202-keys
kubectl get secret -n sealed-secrets -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml > ../dso202-keys/sealing-key.backup.yaml
chmod 600 ../dso202-keys/sealing-key.backup.yaml
ls -l ../dso202-keys/
git status --short
```

```text
total 8
-rw------- 1 tenzin tenzin 7087 Nov 28 04:15 sealing-key.backup.yaml
?? docs/screenshots/task4-01-sealed-secrets-commit.png
?? docs/screenshots/task4-02-controller-running.png
```

The file is only readable by me, and `git status` does not list it because it is outside the repository. I never opened it or showed its contents.

![Key backup](screenshots/task4-03-key-backup.png)

### 4.3 Plaintext input (Task 4, step 3)

The brief asks for the values to be typed in an editor so that they stay out of the shell history. I got the same result a different way: a short loop generated a random 32 character password for each environment with `openssl rand -hex 16` and wrote it straight into the file, so the values were never typed, printed or saved in the history. `DB_*` and `POSTGRES_*` carry the same values, and dev and staging have different passwords.

```bash
ls -l secrets-plain/
cut -d= -f1 secrets-plain/dev.env
cmp -s <(grep DB_PASSWORD secrets-plain/dev.env) <(grep DB_PASSWORD secrets-plain/staging.env) && echo "SAME passwords" || echo "dev and staging passwords differ"
git status --short --ignored | grep secrets
```

```text
total 8
-rw------- 1 tenzin tenzin 136 Nov 28 04:17 dev.env
-rw------- 1 tenzin tenzin 136 Nov 28 04:17 staging.env
DB_USER
DB_PASSWORD
POSTGRES_USER
POSTGRES_PASSWORD
dev and staging passwords differ
?? docs/screenshots/task4-01-sealed-secrets-commit.png
!! secrets-plain/
```

`!!` means Git ignores `secrets-plain/`, because of the rule in Listing 1.

![Plaintext ignored](screenshots/task4-04-plaintext-ignored.png)

### 4.4 Sealing (Task 4, step 4)

```bash
export SEALED_SECRETS_CONTROLLER_NAMESPACE=sealed-secrets
kubectl create secret generic tasktracker-credentials \
  --namespace dso202-dev \
  --from-env-file=secrets-plain/dev.env \
  --dry-run=client -o yaml \
  | kubeseal --format yaml \
  > platform/dev/tasktracker-credentials.sealed.yaml
# the same again with dso202-staging and secrets-plain/staging.env
ls -l platform/*/tasktracker-credentials.sealed.yaml
grep -E 'kind:|name:|namespace:|DB_|POSTGRES_' platform/dev/tasktracker-credentials.sealed.yaml | cut -c1-60
```

```text
-rw-r--r-- 1 tenzin tenzin 3255 Nov 28 04:17 platform/dev/tasktracker-credentials.sealed.yaml
-rw-r--r-- 1 tenzin tenzin 3263 Nov 28 04:17 platform/staging/tasktracker-credentials.sealed.yaml
kind: SealedSecret
  name: tasktracker-credentials
  namespace: dso202-dev
    DB_PASSWORD: AgA9HSkFbmrqLNa/Bq8SD8FHOIRQMJLzdeaCGyq0gdM
    DB_USER: AgBpFX63oSp6A6tOjJOdIHuug8I/sqJjWSiwZYZWh+pemkl
    POSTGRES_PASSWORD: AgAj+6ZbrXM1L3AkDDwBY+nLD9UU5CDtdxK46
    POSTGRES_USER: AgAzH4SKXMn5k20SC33KY34li95U4UkE89/JguwdP
      name: tasktracker-credentials
      namespace: dso202-dev
```

The file has the same shape as Listing 12. The plaintext Secret was never written to disk: `--dry-run=client` only prints it, and `kubeseal` encrypts it inside the pipe. I added the standard comment header to both sealed files, which does not change the encrypted data.

![Sealed files](screenshots/task4-05-sealed-files.png)

### 4.5 Platform directories and Applications (Task 4, step 5)

| File | Source |
| --- | --- |
| `platform/dev/namespace.yaml` | Listing 11 |
| `platform/staging/namespace.yaml` | Listing 11 with the name and labels changed to staging |
| `platform/<env>/quota-and-limits.yaml` | Assignment 2 (Task 1) |
| `platform/<env>/rbac.yaml` | Written by me: a read only Role (`get`, `list`, `watch` on Pods, Pod logs, Services, ConfigMaps and Deployments) and a RoleBinding to the group `dso202-developers`. I did not do the optional RBAC part in Assignment 2, so there was no file to copy |
| `platform/<env>/tasktracker-credentials.sealed.yaml` | Generated with `kubeseal` (4.4) |
| `argocd/applications/platform-dev.yaml` | Listing 10 |
| `argocd/applications/platform-staging.yaml` | Listing 10 with the name, path and destination namespace changed |

```bash
git log --oneline -3
```

```text
fe77654 (HEAD -> main, origin/main) Adding platform layer
f2553e7 Adding sealed credentials
1d3624e Adding sealed secrets app
```

### 4.6 Result (Task 4, step 6)

```bash
kubectl get applications -n argocd
kubectl get namespaces | grep dso202
kubectl get sealedsecret -n dso202-dev
kubectl describe secret tasktracker-credentials -n dso202-dev
kubectl get resourcequota,limitrange -n dso202-dev
```

```text
NAME               SYNC STATUS   HEALTH STATUS
platform-dev       Synced        Healthy
platform-staging   Synced        Healthy
root               Synced        Healthy
sealed-secrets     Synced        Healthy
dso202-dev           Active   51s
dso202-staging       Active   51s
NAME                      STATUS   SYNCED   AGE
tasktracker-credentials            True     50s
Name:         tasktracker-credentials
Namespace:    dso202-dev
Labels:       <none>
Annotations:  <none>

Type:  Opaque

Data
====
DB_PASSWORD:        32 bytes
DB_USER:            8 bytes
POSTGRES_PASSWORD:  32 bytes
POSTGRES_USER:      8 bytes
NAME                               REQUEST                                                     LIMIT                                          AGE
resourcequota/task-tracker-quota   pods: 0/6, requests.cpu: 0/750m, requests.memory: 0/768Mi   limits.cpu: 0/1800m, limits.memory: 0/1536Mi   51s

NAME                             CREATED AT
limitrange/task-tracker-limits   2026-11-27T22:20:43Z
```

Both platform Applications are `Synced` and `Healthy`. Argo CD created both namespaces, the quota and the limits from Git, and the controller decrypted the SealedSecret into a normal Secret with the four keys (`SYNCED True`). `kubectl describe` only shows key names and sizes, never values.

![Platform healthy](screenshots/task4-06-platform-healthy.png)

### 4.7 Problem found before the history search, and fix

Before running step 7 I noticed a problem. My first credentials used the same user name as the dummy user from the Assignment 3 chart. The chart I copied in Task 1 still had the dummy user and password from the Assignment 3 chart (commit `b140427`, removed in `4504a81`) in `values.yaml` and `secret.yaml`. Git history is permanent, so a search for that user name would find that old commit.

Nothing was running on these credentials yet, so I generated new ones with user names that have never been in the repository (`tracker_dev` and `tracker_staging`) and new random passwords, sealed them again, and committed the new sealed files:

```text
9b8dd31 (HEAD -> main, origin/main) Updating sealed credentials
```

The old dummy values in history belong to the Assignment 3 chart and are not used anywhere in this assignment.

### 4.8 No plaintext in Git (Task 4, step 7)

I searched the whole history for every credential value. The loop reads each value from the plaintext file and passes it to `git log -p --all -S`, so only the key name and the number of lines found are printed, never the value.

```bash
kubectl get applications -n argocd
kubectl describe secret tasktracker-credentials -n dso202-dev | grep -E 'DB_|POSTGRES_'
kubectl describe secret tasktracker-credentials -n dso202-staging | grep -E 'DB_|POSTGRES_'
for env in dev staging; do
  while IFS='=' read -r key value; do
    echo "$env $key: $(git log -p --all -S"$value" | head | wc -l) lines found"
  done < secrets-plain/$env.env
done
git status --short --ignored
```

```text
NAME               SYNC STATUS   HEALTH STATUS
platform-dev       Synced        Healthy
platform-staging   Synced        Healthy
root               Synced        Healthy
sealed-secrets     Synced        Healthy
DB_PASSWORD:        32 bytes
DB_USER:            11 bytes
POSTGRES_PASSWORD:  32 bytes
POSTGRES_USER:      11 bytes
DB_PASSWORD:        32 bytes
DB_USER:            15 bytes
POSTGRES_PASSWORD:  32 bytes
POSTGRES_USER:      15 bytes
--- history search, one line per credential value (0 = not found anywhere in Git) ---
dev DB_USER: 0 lines found
dev DB_PASSWORD: 0 lines found
dev POSTGRES_USER: 0 lines found
dev POSTGRES_PASSWORD: 0 lines found
staging DB_USER: 0 lines found
staging DB_PASSWORD: 0 lines found
staging POSTGRES_USER: 0 lines found
staging POSTGRES_PASSWORD: 0 lines found
?? docs/screenshots/task4-01-sealed-secrets-commit.png
?? docs/screenshots/task4-02-controller-running.png
?? docs/screenshots/task4-03-key-backup.png
?? docs/screenshots/task4-04-plaintext-ignored.png
?? docs/screenshots/task4-05-sealed-files.png
?? docs/screenshots/task4-06-platform-healthy.png
!! docs/screenshots/sc.md
!! secrets-plain/
```

Keys tested: `DB_USER`, `DB_PASSWORD`, `POSTGRES_USER` and `POSTGRES_PASSWORD` for both dev and staging. All eight searches found nothing. The new Secrets are live in both namespaces (the user name is now 11 bytes in dev and 15 bytes in staging).

![History search](screenshots/task4-07-history-search.png)

After that I deleted the plaintext input, as step 4 says:

```bash
rm secrets-plain/*.env
rmdir secrets-plain
ls secrets-plain
ls -l ../dso202-keys/
```

```text
ls: cannot access 'secrets-plain': No such file or directory
total 8
-rw------- 1 tenzin tenzin 7087 Nov 28 04:15 sealing-key.backup.yaml
```

The passwords were random and nothing needs them again. A rebuild (Task 9) uses the same sealed files together with the backed up key.

![Plaintext deleted](screenshots/task4-08-plaintext-deleted.png)

### 4.9 Q2

**What does strict scope prevent, what is lost if the sealing key is lost, and what must be done?**

With strict scope, the name and the namespace are part of what is encrypted. So a SealedSecret can only become a Secret with exactly that name, in exactly that namespace. This stops someone from copying the sealed dev credentials into another namespace, or under another name, to get them decrypted in a place where they are allowed to read Secrets. It also stops one environment from using another environment's credentials by mistake. That is why I had to seal dev and staging separately.

If the sealing key is lost, nobody can ever read the SealedSecrets in the repository again, because only that private key can decrypt them. The Secrets that already exist in the running cluster keep working. But a new cluster cannot create them. After a rebuild, the platform Applications would go `Degraded` with `no key could decrypt secret`, and the workloads could not start without their credentials. To fix it, I would have to:

1. install the controller, so it makes a new key;
2. get the plaintext values again, or choose new ones and change the database password to match;
3. seal every Secret again for each namespace with the new key, and commit the new files;
4. take a backup of the new key straight away.

---

## Task 5: Deliver the Workloads to dev and staging

### 5.1 Images in the new cluster

The new cluster cannot pull the `1.0` images from Docker Hub because they are built for arm64 only (Task 1, section 1.2), so I loaded my amd64 builds into every node, as section 13 of the brief describes. The chart uses `imagePullPolicy: IfNotPresent`, so the nodes use these copies.

```bash
for img in dso202-frontend dso202-backend dso202-db; do
  kind load docker-image sarojsanyasi/$img:1.0 --name dso202-gitops
done
docker exec dso202-gitops-worker crictl images | grep dso202
docker exec dso202-gitops-worker2 crictl images | grep dso202
```

```text
Image: "sarojsanyasi/dso202-frontend:1.0" with ID "sha256:c6e7d50ab698355b180bfd202f13f1f5e084938ee736c6c85c2ec8a91249edc3" not yet present on node "dso202-gitops-control-plane", loading...
Image: "sarojsanyasi/dso202-frontend:1.0" with ID "sha256:c6e7d50ab698355b180bfd202f13f1f5e084938ee736c6c85c2ec8a91249edc3" not yet present on node "dso202-gitops-worker", loading...
Image: "sarojsanyasi/dso202-frontend:1.0" with ID "sha256:c6e7d50ab698355b180bfd202f13f1f5e084938ee736c6c85c2ec8a91249edc3" not yet present on node "dso202-gitops-worker2", loading...
Image: "sarojsanyasi/dso202-backend:1.0" with ID "sha256:f33c3d8cfe810f103c65e0cc11bf19f966605d76634995b1a7875d1e9fbc91c8" not yet present on node "dso202-gitops-control-plane", loading...
Image: "sarojsanyasi/dso202-backend:1.0" with ID "sha256:f33c3d8cfe810f103c65e0cc11bf19f966605d76634995b1a7875d1e9fbc91c8" not yet present on node "dso202-gitops-worker", loading...
Image: "sarojsanyasi/dso202-backend:1.0" with ID "sha256:f33c3d8cfe810f103c65e0cc11bf19f966605d76634995b1a7875d1e9fbc91c8" not yet present on node "dso202-gitops-worker2", loading...
Image: "sarojsanyasi/dso202-db:1.0" with ID "sha256:47307c62830053aaa78f4f8afd3120fd2ed2f2fb35a9400eb37e0a10fdf8ab56" not yet present on node "dso202-gitops-control-plane", loading...
Image: "sarojsanyasi/dso202-db:1.0" with ID "sha256:47307c62830053aaa78f4f8afd3120fd2ed2f2fb35a9400eb37e0a10fdf8ab56" not yet present on node "dso202-gitops-worker", loading...
Image: "sarojsanyasi/dso202-db:1.0" with ID "sha256:47307c62830053aaa78f4f8afd3120fd2ed2f2fb35a9400eb37e0a10fdf8ab56" not yet present on node "dso202-gitops-worker2", loading...
docker.io/sarojsanyasi/dso202-backend           1.0                  a79c445588905       58.6MB
docker.io/sarojsanyasi/dso202-db                1.0                  f1946bf28a518       117MB
docker.io/sarojsanyasi/dso202-frontend          1.0                  c3941f0f16274       28.8MB
docker.io/sarojsanyasi/dso202-backend           1.0                  a79c445588905       58.6MB
docker.io/sarojsanyasi/dso202-db                1.0                  f1946bf28a518       117MB
docker.io/sarojsanyasi/dso202-frontend          1.0                  c3941f0f16274       28.8MB
```

![Images loaded](screenshots/task5-01-images-loaded.png)

### 5.2 Smoke test (Task 5, step 1)

I added `charts/tasktracker/templates/smoke-test-job.yaml` from Listing 13. The backend Service in my chart is already called `backend-svc`, so the name in the listing did not need changing. I changed one thing: the listing asks for `10m` CPU and `16Mi` memory (limits `50m` and `32Mi`), but the Assignment 2 LimitRange in `platform/<env>/quota-and-limits.yaml` has a minimum of `50m` CPU and `64Mi` memory per container, so the API server would reject that Pod. I set the requests and limits to `50m` and `64Mi`, the smallest values the LimitRange allows, and wrote the reason in a comment.

```bash
helm lint charts/tasktracker -f environments/dev/values.yaml | tail -2
helm lint charts/tasktracker -f environments/staging/values.yaml | tail -2
helm template tasktracker charts/tasktracker -f environments/dev/values.yaml | grep '^kind:' | sort | uniq -c
```

```text
1 chart(s) linted, 0 chart(s) failed

1 chart(s) linted, 0 chart(s) failed
      1 kind: ConfigMap
      3 kind: Deployment
      1 kind: Job
      1 kind: PersistentVolumeClaim
      3 kind: Service
```

The chart now also renders the Job, and every kind is in the `dso202` whitelist from Task 3.

![Smoke test lint](screenshots/task5-02-smoke-test-lint.png)

### 5.3 Baseline tag (Task 5, step 2)

```bash
git push origin main
git tag -a v1.0.0 -m "Baseline release: images 1.0"
git push origin v1.0.0
git log --oneline --decorate -3
git ls-remote --tags origin
git ls-tree -r --name-only v1.0.0 | grep -E 'smoke-test|environments/staging'
```

```text
77d54f5 (HEAD -> main, tag: v1.0.0, origin/main) Adding smoke test
d4d17f7 Adding task 4 evidence
9b8dd31 Updating sealed credentials
cc1ac7ba53edcb5e54916831988876471ecac300        refs/tags/v1.0.0
77d54f53b44ac471ee62d13dc65d42ee7d6b105f        refs/tags/v1.0.0^{}
charts/tasktracker/templates/smoke-test-job.yaml
docs/screenshots/task5-02-smoke-test-lint.png
environments/staging/values.yaml
```

The tag `v1.0.0` points at the commit with the smoke test, it is on GitHub, and the tagged commit contains the chart, the smoke test and `environments/staging/values.yaml`, which staging reads from the tag.

![Tag v1.0.0](screenshots/task5-03-tag-v1.0.0.png)

### 5.4 Applications and wave order (Task 5, steps 3 and 4)

I added `argocd/applications/tasktracker-dev.yaml` (Listing 14) and `argocd/applications/tasktracker-staging.yaml` (Listing 15) and pushed them. I started the Pod watch in a separate terminal before pushing, so the creation order would be visible.

```bash
git add argocd/applications/tasktracker-dev.yaml argocd/applications/tasktracker-staging.yaml
git commit -q -m "Adding tasktracker apps"
git push -q
argocd app get root --refresh > /dev/null
kubectl get applications -n argocd -w
```

```text
bfc35fc (HEAD -> main, origin/main) Adding tasktracker apps
NAME               SYNC STATUS   HEALTH STATUS
platform-dev       Synced        Healthy
platform-staging   Synced        Healthy
root               OutOfSync     Healthy
sealed-secrets     Synced        Healthy
root               OutOfSync     Healthy
root               OutOfSync     Healthy
root               OutOfSync     Healthy
tasktracker-staging                 
tasktracker-dev                     
root                  OutOfSync     Healthy
root                  OutOfSync     Healthy
root                  OutOfSync     Healthy
root                  OutOfSync     Healthy
root                  OutOfSync     Healthy
root                  Synced        Progressing
root                  Synced        Progressing
root                  Synced        Progressing
tasktracker-staging   OutOfSync     Missing
tasktracker-dev                     
tasktracker-dev                     
tasktracker-dev       OutOfSync     Missing
root                  Synced        Healthy
tasktracker-dev       OutOfSync     Healthy
tasktracker-dev       OutOfSync     Progressing
tasktracker-dev       OutOfSync     Progressing
root                  Synced        Progressing
tasktracker-dev       OutOfSync     Progressing
tasktracker-dev       OutOfSync     Progressing
tasktracker-dev       OutOfSync     Progressing
tasktracker-dev       OutOfSync     Healthy
root                  Synced        Healthy
tasktracker-dev       OutOfSync     Healthy
tasktracker-dev       OutOfSync     Progressing
root                  Synced        Progressing
tasktracker-dev       OutOfSync     Progressing
tasktracker-dev       OutOfSync     Progressing
tasktracker-dev       OutOfSync     Healthy
root                  Synced        Healthy
tasktracker-dev       Synced        Progressing
root                  Synced        Progressing
tasktracker-dev       Synced        Progressing
tasktracker-dev       Synced        Progressing
```

The root created both Applications. `tasktracker-staging` stayed `OutOfSync` and `Missing`, because it has no automated sync. `tasktracker-dev` went through `Progressing` while each wave started, and a few seconds after this output it reached `Synced` and `Healthy` (section 5.5). Each time dev was `Progressing`, the root also showed `Progressing`, which shows the health check from Listing 4 passing a child's health up to the root.

![Applications watch](screenshots/task5-04-apps-watch.png)

```bash
kubectl get pods -n dso202-dev -w
```

```text
NAME                             READY   STATUS    RESTARTS   AGE
db-deployment-5779fcdd45-nx55s   0/1     Pending   0          0s
db-deployment-5779fcdd45-nx55s   0/1     Pending   0          0s
db-deployment-5779fcdd45-nx55s   0/1     Pending   0          4s
db-deployment-5779fcdd45-nx55s   0/1     ContainerCreating   0          4s
db-deployment-5779fcdd45-nx55s   0/1     ContainerCreating   0          5s
db-deployment-5779fcdd45-nx55s   0/1     Running             0          5s
db-deployment-5779fcdd45-nx55s   1/1     Running             0          16s
db-deployment-5779fcdd45-nx55s   1/1     Running             0          16s
backend-deployment-6ddcd5958b-tk9c7   0/1     Pending             0          0s
backend-deployment-6ddcd5958b-tk9c7   0/1     Pending             0          0s
backend-deployment-6ddcd5958b-tk9c7   0/1     ContainerCreating   0          0s
backend-deployment-6ddcd5958b-tk9c7   0/1     ContainerCreating   0          1s
backend-deployment-6ddcd5958b-tk9c7   0/1     Running             0          1s
backend-deployment-6ddcd5958b-tk9c7   1/1     Running             0          7s
backend-deployment-6ddcd5958b-tk9c7   1/1     Running             0          7s
frontend-deployment-569d549cd-gdtpp   0/1     Pending             0          0s
frontend-deployment-569d549cd-gdtpp   0/1     Pending             0          0s
frontend-deployment-569d549cd-gdtpp   0/1     ContainerCreating   0          0s
frontend-deployment-569d549cd-gdtpp   0/1     ContainerCreating   0          1s
frontend-deployment-569d549cd-gdtpp   0/1     Running             0          2s
frontend-deployment-569d549cd-gdtpp   1/1     Running             0          7s
frontend-deployment-569d549cd-gdtpp   1/1     Running             0          7s
tasktracker-smoke-test-bbgnv          0/1     Pending             0          0s
tasktracker-smoke-test-bbgnv          0/1     Pending             0          0s
tasktracker-smoke-test-bbgnv          0/1     ContainerCreating   0          0s
tasktracker-smoke-test-bbgnv          0/1     ContainerCreating   0          2s
```

The Pods were created in wave order. The database Pod became ready (`1/1`) before the backend Pod even existed, the backend became ready before the frontend Pod was created, and the smoke test Pod only started after the frontend was ready. Argo CD waited for each wave to be `Healthy` (readiness probes, chart contract C4 and C5) before applying the next one.

![Pod creation order](screenshots/task5-05-pod-order.png)

### 5.5 Smoke test and dev status (Task 5, step 4)

```bash
kubectl get job -n dso202-dev
kubectl logs job/tasktracker-smoke-test -n dso202-dev
argocd app get tasktracker-dev
```

```text
NAME                     STATUS     COMPLETIONS   DURATION   AGE
tasktracker-smoke-test   Complete   1/1           13s        3m6s
[{"id":1,"title":"Set up kind cluster","description":"Bring up the local cluster from Practical 1","status":"done","created_at":"2026-11-27T22:30:28.954Z"},{"id":2,"title":"Write namespace manifest","description":"One namespace for all assignment resources","status":"in_progress","created_at":"2026-11-27T22:30:28.954Z"},{"id":3,"title":"Wire ConfigMap and Secret","description":"DB_* and POSTGRES_* must carry matching values","status":"pending","created_at":"2026-11-27T22:30:28.954Z"}]Name:               argocd/tasktracker-dev
Project:            dso202
Server:             https://kubernetes.default.svc
Namespace:          dso202-dev
URL:                https://localhost:8080/applications/tasktracker-dev
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Path:             charts/tasktracker
  Helm Values:      ../../environments/dev/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (bfc35fc)
Health Status:      Healthy

GROUP  KIND                   NAMESPACE   NAME                    STATUS     HEALTH   HOOK      MESSAGE
       ConfigMap              dso202-dev  task-tracker-config     Synced                        configmap/task-tracker-config created
       PersistentVolumeClaim  dso202-dev  db-pvc                  Synced     Healthy            persistentvolumeclaim/db-pvc created
       Service                dso202-dev  db-svc                  Synced     Healthy            service/db-svc created
apps   Deployment             dso202-dev  db-deployment           Synced     Healthy            deployment.apps/db-deployment created
       Service                dso202-dev  backend-svc             Synced     Healthy            service/backend-svc created
apps   Deployment             dso202-dev  backend-deployment      Synced     Healthy            deployment.apps/backend-deployment created
       Service                dso202-dev  frontend-svc            Synced     Healthy            service/frontend-svc created
apps   Deployment             dso202-dev  frontend-deployment     Synced     Healthy            deployment.apps/frontend-deployment created
batch  Job                    dso202-dev  tasktracker-smoke-test  Succeeded  Synced   PostSync  Reached expected number of succeeded pods
```

The smoke test Job completed in 13 seconds. Its log is the task list returned by `GET /api/tasks`, which reads from PostgreSQL, so the backend, `backend-svc` and the database work together. `tasktracker-dev` is `Synced` to `main` and `Healthy`, and the PostSync hook is `Succeeded`.

![Smoke test and dev](screenshots/task5-06-smoke-test-dev.png)

![Dev resource tree](screenshots/task5-07-dev-tree-ui.png)

### 5.6 CRUD cycle in dev (Task 5, step 4)

The frontend is a static page. When it starts, it writes `BACKEND_URL` into `config.js`, and the browser then calls the backend directly:

```bash
curl -s http://localhost:30080/config.js
grep -i backend-svc /mnt/c/Windows/System32/drivers/etc/hosts
```

```text
// Rendered at container start by docker-entrypoint.sh via envsubst.
// Static assets can't read environment variables at request time, so the
// real value gets baked into config.js once, right before nginx starts.
window.__CONFIG__ = {
  BACKEND_URL: "http://backend-svc:8080"
};
127.0.0.1    backend-svc
```

As in Assignment 1, my Windows hosts file points `backend-svc` at my laptop, so the browser needs the backend on `localhost:8080`. Port 8080 was in use by the Argo CD port forward, so for the test I stopped it for a few minutes, ran `kubectl port-forward svc/backend-svc -n dso202-dev 8080:8080`, and started the Argo CD port forward again afterwards.

In the browser at `http://localhost:30080` I did the full cycle: the page read the three tasks from the database (BACKEND + DB ONLINE), I created a task "GitOps test", changed its status from pending to done, and deleted it.

![CRUD read](screenshots/task5-08-crud-read.png)

![CRUD create](screenshots/task5-09-crud-create.png)

![CRUD update](screenshots/task5-10-crud-update.png)

![CRUD delete](screenshots/task5-11-crud-delete.png)

I also did the cycle against the API with `curl`, so there is text output as well:

```text
== CREATE
{"id":4,"title":"GitOps curl test","description":"CRUD from the terminal","status":"pending","created_at":"2026-11-27T22:39:40.011Z"}
HTTP 201
== READ
[{"id":1,"title":"Set up kind cluster","description":"Bring up the local cluster from Practical 1","status":"done","created_at":"2026-11-27T22:30:28.954Z"},{"id":2,"title":"Write namespace manifest","description":"One namespace for all assignment resources","status":"in_progress","created_at":"2026-11-27T22:30:28.954Z"},{"id":3,"title":"Wire ConfigMap and Secret","description":"DB_* and POSTGRES_* must carry matching values","status":"pending","created_at":"2026-11-27T22:30:28.954Z"},{"id":4,"title":"GitOps curl test","description":"CRUD from the terminal","status":"pending","created_at":"2026-11-27T22:39:40.011Z"}]
== UPDATE
{"id":4,"title":"GitOps curl test","description":"CRUD from the terminal","status":"done","created_at":"2026-11-27T22:39:40.011Z"}
HTTP 200
== READ after update
{"id":4,"title":"GitOps curl test","description":"CRUD from the terminal","status":"done","created_at":"2026-11-27T22:39:40.011Z"}
== DELETE
HTTP 204
== READ after delete
[{"id":1,"title":"Set up kind cluster","description":"Bring up the local cluster from Practical 1","status":"done","created_at":"2026-11-27T22:30:28.954Z"},{"id":2,"title":"Write namespace manifest","description":"One namespace for all assignment resources","status":"in_progress","created_at":"2026-11-27T22:30:28.954Z"},{"id":3,"title":"Wire ConfigMap and Secret","description":"DB_* and POSTGRES_* must carry matching values","status":"pending","created_at":"2026-11-27T22:30:28.954Z"}]
```

Create returned `201`, update `200` (the backend uses `PUT` for updates; I first tried `PATCH`, which returned `404 Cannot PATCH`) and delete `204`, and the task was gone afterwards. The screenshot is from a second, cleaner run of the same cycle in one block.

![CRUD through the API](screenshots/task5-12-crud-api.png)

### 5.7 Staging (Task 5, step 5)

Before the first sync:

```bash
kubectl get applications -n argocd
argocd app get root | sed -n '1,16p'
argocd app get tasktracker-staging
```

```text
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   OutOfSync     Missing
Name:               argocd/root
Project:            platform
Server:             https://kubernetes.default.svc
Namespace:          argocd
URL:                https://localhost:8080/applications/root
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Path:             argocd
SyncWindow:         Sync Allowed
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (bfc35fc)
Health Status:      Healthy

GROUP        KIND         NAMESPACE  NAME                 STATUS  HEALTH   HOOK  MESSAGE
argoproj.io  Application  argocd     tasktracker-staging  Synced  Missing        application.argoproj.io/tasktracker-staging unchanged
Name:               argocd/tasktracker-staging
Project:            dso202
Server:             https://kubernetes.default.svc
Namespace:          dso202-staging
URL:                https://localhost:8080/applications/tasktracker-staging
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           v1.0.0
  Path:             charts/tasktracker
  Helm Values:      ../../environments/staging/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Manual
Sync Status:        OutOfSync from v1.0.0 (77d54f5)
Health Status:      Missing

GROUP  KIND                   NAMESPACE       NAME                 STATUS     HEALTH   HOOK  MESSAGE
       ConfigMap              dso202-staging  task-tracker-config  OutOfSync  Missing        
       PersistentVolumeClaim  dso202-staging  db-pvc               OutOfSync  Missing        
       Service                dso202-staging  backend-svc          OutOfSync  Missing        
       Service                dso202-staging  db-svc               OutOfSync  Missing        
       Service                dso202-staging  frontend-svc         OutOfSync  Missing        
apps   Deployment             dso202-staging  backend-deployment   OutOfSync  Missing        
apps   Deployment             dso202-staging  db-deployment        OutOfSync  Missing        
apps   Deployment             dso202-staging  frontend-deployment  OutOfSync  Missing        
```

Staging read tag `v1.0.0` but applied nothing, because it has no automated sync. The brief says the root should not be `Healthy` at this point. On my cluster the root showed `Healthy`, while its resource list shows the child `tasktracker-staging` with health `Missing`. So the Lua check from Listing 4 does pass the child's health up, but Argo CD v3.5.6 did not count `Missing` as unhealthy for the root's overall status. The root did go `Progressing` while `tasktracker-dev` was `Progressing` (section 5.4), so the health check itself works.

![Root before the staging sync](screenshots/task5-13-root-before-staging-sync.png)

Then I synchronised staging by hand:

```bash
argocd app sync tasktracker-staging
kubectl get applications -n argocd
argocd app get root | sed -n '13,20p'
argocd app get tasktracker-staging
kubectl get pods,svc -n dso202-staging
```

```text
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
Health Status:      Healthy

GROUP        KIND         NAMESPACE  NAME                 STATUS  HEALTH   HOOK  MESSAGE
argoproj.io  Application  argocd     tasktracker-staging  Synced  Healthy        application.argoproj.io/tasktracker-staging unchanged
argoproj.io  Application  argocd     tasktracker-dev      Synced  Healthy        application.argoproj.io/tasktracker-dev unchanged
argoproj.io  AppProject   argocd     dso202               Synced                 
argoproj.io  Application  argocd     platform-dev         Synced  Healthy        
argoproj.io  Application  argocd     platform-staging     Synced  Healthy        
Name:               argocd/tasktracker-staging
Project:            dso202
Server:             https://kubernetes.default.svc
Namespace:          dso202-staging
URL:                https://localhost:8080/applications/tasktracker-staging
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           v1.0.0
  Path:             charts/tasktracker
  Helm Values:      ../../environments/staging/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Manual
Sync Status:        Synced to v1.0.0 (77d54f5)
Health Status:      Healthy

GROUP  KIND                   NAMESPACE       NAME                    STATUS     HEALTH   HOOK      MESSAGE
       ConfigMap              dso202-staging  task-tracker-config     Synced                        configmap/task-tracker-config created
       PersistentVolumeClaim  dso202-staging  db-pvc                  Synced     Healthy            persistentvolumeclaim/db-pvc created
       Service                dso202-staging  db-svc                  Synced     Healthy            service/db-svc created
apps   Deployment             dso202-staging  db-deployment           Synced     Healthy            deployment.apps/db-deployment created
       Service                dso202-staging  backend-svc             Synced     Healthy            service/backend-svc created
apps   Deployment             dso202-staging  backend-deployment      Synced     Healthy            deployment.apps/backend-deployment created
       Service                dso202-staging  frontend-svc            Synced     Healthy            service/frontend-svc created
apps   Deployment             dso202-staging  frontend-deployment     Synced     Healthy            deployment.apps/frontend-deployment created
batch  Job                    dso202-staging  tasktracker-smoke-test  Succeeded  Synced   PostSync  Reached expected number of succeeded pods
NAME                                       READY   STATUS      RESTARTS   AGE
pod/backend-deployment-6b44979fdb-4z7r2    1/1     Running     0          42s
pod/db-deployment-7f5d89fc45-pnb48         1/1     Running     0          58s
pod/frontend-deployment-5b569797c4-bcfp4   1/1     Running     0          35s
pod/tasktracker-smoke-test-527d2           0/1     Completed   0          28s

NAME                   TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)          AGE
service/backend-svc    ClusterIP   10.96.114.49   <none>        8080/TCP         42s
service/db-svc         ClusterIP   None           <none>        5432/TCP         58s
service/frontend-svc   NodePort    10.96.30.99    <none>        8080:30081/TCP   35s
```

After the sync every Application is `Synced` and `Healthy`. Staging is synced to the tag `v1.0.0` (commit `77d54f5`), not to `main`, its smoke test passed too, and the frontend uses NodePort 30081.

![After the staging sync](screenshots/task5-14-after-staging-sync.png)

![Staging synced](screenshots/task5-15-staging-synced.png)

NodePort 30081 is not mapped by the kind configuration, so I reached the staging frontend with a port forward:

```bash
kubectl port-forward -n dso202-staging svc/frontend-svc 8081:8080
```

The page loaded at `http://localhost:8081`, but at first it showed BACKEND UNREACHABLE, because port 8080 on my laptop was the Argo CD port forward and not the staging backend.

![Staging frontend](screenshots/task5-16-staging-frontend.png)

I then stopped the Argo CD port forward for a moment and ran `kubectl port-forward svc/backend-svc -n dso202-staging 8080:8080`. After a reload the staging page showed BACKEND + DB ONLINE with the tasks from the staging database. Afterwards I started the Argo CD port forward again.

![Staging working](screenshots/task5-17-staging-working.png)

### 5.8 Q3

**What is the difference between `Synced` and `Healthy`? Give one example from this task in which an Application is `Synced` but not `Healthy`.**

`Synced` is about Git. It means the live objects in the cluster match what the repository says at the target revision. `Healthy` is about whether those objects actually work. For example, the Deployments have their Pods ready, the PVC is bound and the Job succeeded. Argo CD checks the two separately. So an Application can match Git exactly and still not work yet. It can also work fine while it no longer matches Git.

In this task I saw it while dev was starting. In the watch in section 5.4 (the last lines are in the screenshot), `tasktracker-dev` shows `Synced` with `Progressing` several times:

```text
tasktracker-dev       Synced        Progressing
root                  Synced        Progressing
tasktracker-dev       Synced        Progressing
tasktracker-dev       Synced        Healthy
```

At that moment Argo CD had already applied the manifests, so the live state matched Git. But the readiness probes of the new Pods had not passed yet, so the Deployments were still rolling out. The opposite case is staging before its first sync (section 5.7). It was `OutOfSync` and `Missing`, because nothing had been applied yet. I could also provoke `Synced` but `Degraded` on purpose, by committing an image or setting that makes a container fail to start. Argo CD applies the commit and shows `Synced`, but the Deployment never becomes ready. After `progressDeadlineSeconds` (120 seconds, chart contract C6) it is reported `Degraded`. Task 7 does exactly this.

---

## Task 6: Access Control for Argo CD Users

### 6.1 The reviewer account (Task 6, step 1)

```bash
argocd account list
```

```text
NAME      ENABLED  CAPABILITIES
admin     true     login
reviewer  true     login
```

Both accounts exist. `reviewer` comes from `accounts.reviewer: login` in Listing 4, so it can sign in but cannot create API tokens.

![Account list](screenshots/task6-01-account-list.png)

### 6.2 Reviewer password (Task 6, step 2)

The brief's command asks for the admin password and the new password in hidden prompts. Pasting into a hidden prompt had failed for me in Task 2, so I passed both values from outside the command line: the admin password straight from the cluster, and a random reviewer password that I generated into a file in `../dso202-keys/` (outside the repository, permission 600). Neither value appears on screen or in my shell history.

```bash
openssl rand -hex 8 > ../dso202-keys/reviewer-password.txt
chmod 600 ../dso202-keys/reviewer-password.txt
argocd account update-password --account reviewer \
  --current-password "$(argocd admin initial-password -n argocd | head -1)" \
  --new-password "$(cat ../dso202-keys/reviewer-password.txt)"
ls -l ../dso202-keys/
```

```text
Password updated
total 12
-rw------- 1 tenzin tenzin   17 Nov 28 05:16 reviewer-password.txt
-rw------- 1 tenzin tenzin 7087 Nov 28 04:15 sealing-key.backup.yaml
```

![Reviewer password](screenshots/task6-02-reviewer-password.png)

### 6.3 What reviewer can and cannot do (Task 6, step 3)

I signed in as `reviewer` under its own context name, so my admin session was not overwritten, and named the context in every command:

```bash
argocd login localhost:8080 --username reviewer --insecure --name reviewer \
  --password "$(cat ../dso202-keys/reviewer-password.txt)"
argocd --argocd-context reviewer app list
argocd --argocd-context reviewer account can-i get applications 'dso202/tasktracker-dev'
argocd --argocd-context reviewer account can-i sync applications 'dso202/tasktracker-dev'
argocd --argocd-context reviewer account can-i get logs 'dso202/tasktracker-dev'
argocd --argocd-context reviewer proj get platform
```

```text
'reviewer:login' logged in successfully
Context 'reviewer' updated
NAME                        CLUSTER                         NAMESPACE       PROJECT  STATUS  HEALTH   SYNCPOLICY  CONDITIONS  REPO                                             PATH                TARGET
argocd/tasktracker-dev      https://kubernetes.default.svc  dso202-dev      dso202   Synced  Healthy  Auto-Prune  <none>      https://github.com/Eyemusican/dso202-gitops.git  charts/tasktracker  main
argocd/tasktracker-staging  https://kubernetes.default.svc  dso202-staging  dso202   Synced  Healthy  Manual      <none>      https://github.com/Eyemusican/dso202-gitops.git  charts/tasktracker  v1.0.0
yes
no
no
{"level":"fatal","msg":"rpc error: code = PermissionDenied desc = permission denied: projects, get, platform, sub: reviewer, iat: 2026-11-27T23:17:11Z","time":"2026-11-28T05:17:12+06:00"}
```

This matches the brief: `reviewer` only sees the two Applications in the `dso202` project (not `root`, `sealed-secrets` or the platform Applications), `get applications` is `yes`, `sync applications` is `no`, `get logs` is `no`, and reading the `platform` project is denied.

![Reviewer CLI tests](screenshots/task6-03-reviewer-cli-tests.png)

In a private browser window signed in as `reviewer`, only the two Task Tracker Applications were listed. Pressing Sync on `tasktracker-dev` was refused with `permission denied: applications, sync, dso202/tasktracker-dev, sub: reviewer`, and the panel of `backend-deployment` had only the Summary and Events tabs, with no Logs tab.

![Reviewer UI app list](screenshots/task6-04-reviewer-ui-apps.png)

![Reviewer sync denied](screenshots/task6-05-reviewer-sync-denied.png)

![Reviewer logs hidden](screenshots/task6-06-reviewer-logs-hidden.png)

### 6.4 Granting log access (Task 6, step 4)

I removed the `#` in front of the logs rule in Listing 5 and committed it:

```bash
git diff
git add bootstrap/argocd/argocd-rbac-cm-patch.yaml
git commit -q -m "Updating reviewer rbac"
git push -q
git log --oneline -1
```

```text
diff --git a/bootstrap/argocd/argocd-rbac-cm-patch.yaml b/bootstrap/argocd/argocd-rbac-cm-patch.yaml
index d188ca8..1d07828 100644
--- a/bootstrap/argocd/argocd-rbac-cm-patch.yaml
+++ b/bootstrap/argocd/argocd-rbac-cm-patch.yaml
@@ -24,4 +24,4 @@ data:
     # Task 6, step 4 adds the line below. Until it is present, container logs
     # are hidden from this account: since Argo CD 3.0, logs are a separate RBAC
     # resource and are no longer implied by read access to the application.
-    # p, reviewer, logs, get, dso202/*, allow
+    p, reviewer, logs, get, dso202/*, allow
acdfdcd (HEAD -> main, origin/main) Updating reviewer rbac
```

![RBAC logs commit](screenshots/task6-07-rbac-logs-commit.png)

This ConfigMap belongs to the bootstrap layer, which the root Application does not manage, so the commit alone changed nothing in the cluster. I applied the bootstrap layer again by hand:

```bash
kubectl apply -k bootstrap/argocd --server-side --force-conflicts | grep -E 'argocd-rbac-cm|argocd-cm'
argocd --argocd-context reviewer account can-i get logs 'dso202/tasktracker-dev'
```

```text
configmap/argocd-cm serverside-applied
configmap/argocd-cmd-params-cm serverside-applied
configmap/argocd-rbac-cm serverside-applied
yes
```

`get logs` changed from `no` to `yes`.

![Logs allowed](screenshots/task6-08-logs-allowed.png)

### 6.5 Problem: no Pod logs in the UI, and fix

The CLI said `yes`, but the reviewer window still showed no Logs tab. I first restarted the API server, as the brief suggests:

```bash
kubectl rollout restart deployment argocd-server -n argocd
kubectl rollout status deployment argocd-server -n argocd --timeout=120s
```

```text
deployment.apps/argocd-server restarted
Waiting for deployment "argocd-server" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "argocd-server" rollout to finish: 1 old replicas are pending termination...
deployment "argocd-server" successfully rolled out
```

That did not change anything. When I opened the Pods view of `tasktracker-dev` it said "Your application has no pod groups", and the resource tree had never shown any ReplicaSets or Pods, not even for `admin`. The reason is the `dso202` project: Argo CD only shows the child objects of an Application whose kind the project permits. My whitelist from Task 3 only allowed the kinds the chart renders, and the ReplicaSets and Pods are not rendered by the chart; Kubernetes creates them from the Deployments and the Job. So they were hidden, and there was no Pod whose logs could be opened.

I added `ReplicaSet` and `Pod` to the whitelist through Git, with a comment explaining why:

```bash
git diff
git add argocd/projects/dso202.yaml
git commit -q -m "Updating dso202 project"
git push -q
git log --oneline -1
```

```text
diff --git a/argocd/projects/dso202.yaml b/argocd/projects/dso202.yaml
index 653efec..dd0dfa9 100644
--- a/argocd/projects/dso202.yaml
+++ b/argocd/projects/dso202.yaml
@@ -53,3 +53,11 @@ spec:
       kind: PersistentVolumeClaim
     - group: batch
       kind: Job
+    # Added in Task 6: the chart does not render these two kinds; Kubernetes
+    # creates them from the Deployments and the Job. Argo CD only shows child
+    # objects whose kind the project permits, so without them the ReplicaSets
+    # and Pods are hidden from the resource tree and their logs cannot be read.
+    - group: apps
+      kind: ReplicaSet
+    - group: ""
+      kind: Pod
d3b3eb4 (HEAD -> main, origin/main) Updating dso202 project
```

The `dso202` project is a file under `argocd/`, so the root Application applied the change by itself. The whitelist still contains no Namespace, ResourceQuota, LimitRange, Role, RoleBinding or SealedSecret, so the project still cannot change its own limits.

### 6.6 Back to the admin session (Task 6, step 5)

Signing in as `reviewer` had made it the current CLI context, so admin commands such as `argocd app get root` were denied. I signed in as `admin` again:

```bash
argocd login localhost:8080 --username admin --insecure \
  --password "$(argocd admin initial-password -n argocd | head -1)"
argocd context
argocd app get root --refresh | sed -n '12,14p'
```

```text
'admin:login' logged in successfully
Context 'localhost:8080' updated
CURRENT  NAME            SERVER
*        localhost:8080  localhost:8080
         reviewer        localhost:8080
Sync Status:        OutOfSync from main (d3b3eb4)
Health Status:      Healthy
```

![Back to admin](screenshots/task6-10-back-to-admin.png)

The root had seen the commit and synced it a few seconds later:

```bash
argocd app get root | sed -n '12,14p'
argocd proj get dso202 | grep -i -E 'namespace|resource'
kubectl get appproject dso202 -n argocd -o jsonpath='{range .spec.namespaceResourceWhitelist[*]}{.group}{"/"}{.kind}{"\n"}{end}'
```

```text
Sync Status:        Synced to main (d3b3eb4)
Health Status:      Healthy

Source Namespaces:           <none>
Allowed Cluster Resources:   <none>
Denied Namespaced Resources: <none>
Orphaned Resources:          disabled
apps/Deployment
/Service
/ConfigMap
/PersistentVolumeClaim
batch/Job
apps/ReplicaSet
/Pod
```

![Whitelist updated](screenshots/task6-11-whitelist-updated.png)

### 6.7 Reviewer session showing Pod logs

After that the Pods appeared in the tree, and in the private window signed in as `reviewer` the backend Pod had a Logs tab with its log lines (`[db] connected` and `[server] listening on :8080`).

![Reviewer session showing Pod logs](screenshots/task6-09-reviewer-logs-visible.png)

### 6.8 Q4

**What does Argo CD RBAC control, what does Kubernetes RBAC control, and where is each configured? What would change in `policy.csv` if SSO were connected?**

Argo CD RBAC controls what a person can do through Argo CD itself, in the UI, the CLI or the API. It decides which Applications and projects they can see, and whether they can sync, delete, read logs, open a terminal and so on. It is configured in the `argocd-rbac-cm` ConfigMap in the `argocd` namespace (`policy.csv` and `policy.default`). In my repository it lives in Git as `bootstrap/argocd/argocd-rbac-cm-patch.yaml`. Local users like `reviewer` are declared in `argocd-cm`.

Kubernetes RBAC controls what a user or ServiceAccount can do directly with the Kubernetes API, for example `kubectl get pods` in a namespace. It is configured with Role, RoleBinding, ClusterRole and ClusterRoleBinding objects. In my repository that is `platform/<env>/rbac.yaml`, delivered by the platform Applications. The two systems are separate. Argo CD acts on the cluster through its own ServiceAccounts, so a person with only Argo CD rights never needs Kubernetes rights. And someone with `kubectl` rights can go around Argo CD completely.

If the organisation's identity provider were connected through SSO, I would not need the local `reviewer` account any more. The rules in `policy.csv` would be written for the groups that the identity provider sends. For example: `g, dso202-reviewers, role:dso202-reviewer`, together with `p, role:dso202-reviewer, applications, get, dso202/*, allow` and the logs rule for that role. Then access is managed by adding people to the group, or removing them, in the identity provider. Nobody has to create and delete local accounts and passwords in Argo CD.

---

## Task 7: A Release, a Faulty Release, and Recovery

### 7.1 The release images

Task 7 needs the frontend and backend images with tag `1.1`. When I started this task they were not on Docker Hub:

```bash
date
for img in dso202-frontend dso202-backend; do
  for tag in 1.0 1.1; do
    echo "== sarojsanyasi/$img:$tag"
    docker manifest inspect sarojsanyasi/$img:$tag 2>&1 | grep -E '"architecture"|no such manifest' | sort -u
  done
done
```

```text
Sat Nov 28 13:37:46 +06 2026
== sarojsanyasi/dso202-frontend:1.0
            "architecture": "arm64",
            "architecture": "unknown",
== sarojsanyasi/dso202-frontend:1.1
no such manifest: docker.io/sarojsanyasi/dso202-frontend:1.1
== sarojsanyasi/dso202-backend:1.0
            "architecture": "arm64",
            "architecture": "unknown",
== sarojsanyasi/dso202-backend:1.1
no such manifest: docker.io/sarojsanyasi/dso202-backend:1.1
```

![1.1 images missing](screenshots/task7-01-images-missing.png)

So I built my own `1.1` images from the Assignment 1 source code, in the same way I built my amd64 `1.0` images, and followed the release notes in section 8 of the brief. I worked on a copy in `~/a4-images/`, outside this repository, so the Assignment 1 source stayed unchanged.

**Frontend 1.1:** "The page header displays the release number. No other change."

```bash
git diff --no-index ~/assignment-1/source/frontend/public/index.html ~/a4-images/frontend/public/index.html
```

```text
@@ -23,7 +23,7 @@
         <h1>Field&nbsp;Log</h1>
         <span id="statusPill" class="status-pill status-pill--pending">checking backend&hellip;</span>
       </div>
-      <p class="subhead">task tracker &mdash; unit i deployment demo</p>
+      <p class="subhead">task tracker &mdash; unit i deployment demo &middot; release 1.1</p>
       <div class="rule"></div>
     </header>
```

![Frontend change](screenshots/task7-02-frontend-change.png)

**Backend 1.1:** "Internal refactoring of configuration loading. The API is unchanged." The release note does not say what the new version needs at start up, and I did not have the tutor's 1.1 source, so I made this change myself to reproduce the faulty release scenario of Part B: the local development defaults are removed, every database setting must be set explicitly, and there is one new setting, `DB_POOL_SIZE`. A missing setting stops the process with a clear log line. The API itself is unchanged.

```bash
git diff --no-index ~/assignment-1/source/backend/src/db.js ~/a4-images/backend/src/db.js
```

```text
@@ -1,13 +1,23 @@
 const { Pool } = require('pg');
 
-// Every value comes from the environment -- no default points at a real
-// host, user, or password, only local-dev placeholders for documentation.
+// Release 1.1: configuration loading refactored. The local-dev defaults are
+// gone, so every database setting must now be set explicitly, including the
+// new DB_POOL_SIZE. A missing setting stops the process with a clear message.
+const REQUIRED = ['DB_HOST', 'DB_PORT', 'DB_NAME', 'DB_USER', 'DB_PASSWORD', 'DB_POOL_SIZE'];
+const missing = REQUIRED.filter((name) => !process.env[name]);
+if (missing.length > 0) {
+  console.error(`[config] missing required environment variable(s): ${missing.join(', ')}`);
+  console.error('[config] release 1.1 requires every database setting to be set explicitly');
+  process.exit(1);
+}
+
 const pool = new Pool({
-  host: process.env.DB_HOST || 'localhost',
-  port: Number(process.env.DB_PORT) || 5432,
-  database: process.env.DB_NAME || 'devdb',
-  user: process.env.DB_USER || 'devuser',
-  password: process.env.DB_PASSWORD || 'devpass',
+  host: process.env.DB_HOST,
+  port: Number(process.env.DB_PORT),
+  database: process.env.DB_NAME,
+  user: process.env.DB_USER,
+  password: process.env.DB_PASSWORD,
+  max: Number(process.env.DB_POOL_SIZE),
 });
```

![Backend change](screenshots/task7-03-backend-change.png)

Then I built both images and loaded them into the kind nodes:

```bash
docker build -t sarojsanyasi/dso202-frontend:1.1 frontend
docker build -t sarojsanyasi/dso202-backend:1.1 backend
docker image inspect sarojsanyasi/dso202-frontend:1.1 sarojsanyasi/dso202-backend:1.1 --format '{{index .RepoTags 0}}  {{.Architecture}}  {{.Created}}'
for img in dso202-frontend dso202-backend; do
  kind load docker-image sarojsanyasi/$img:1.1 --name dso202-gitops
done
docker exec dso202-gitops-worker crictl images | grep dso202
```

```text
sarojsanyasi/dso202-frontend:1.1  amd64  2026-11-28T07:44:19.8094392Z
sarojsanyasi/dso202-backend:1.1  amd64  2026-11-28T07:48:02.224746187Z
Image: "sarojsanyasi/dso202-frontend:1.1" with ID "sha256:9f17018ad346499876711eaeed3c73c3c9d6503eacde15e7f5e6616e952dbe53" not yet present on node "dso202-gitops-control-plane", loading...
Image: "sarojsanyasi/dso202-frontend:1.1" with ID "sha256:9f17018ad346499876711eaeed3c73c3c9d6503eacde15e7f5e6616e952dbe53" not yet present on node "dso202-gitops-worker", loading...
Image: "sarojsanyasi/dso202-frontend:1.1" with ID "sha256:9f17018ad346499876711eaeed3c73c3c9d6503eacde15e7f5e6616e952dbe53" not yet present on node "dso202-gitops-worker2", loading...
Image: "sarojsanyasi/dso202-backend:1.1" with ID "sha256:4439c41e801a3ec2aed7a646ab3d431aed729f97f185f7c46cffe8cdfb0597f6" not yet present on node "dso202-gitops-control-plane", loading...
Image: "sarojsanyasi/dso202-backend:1.1" with ID "sha256:4439c41e801a3ec2aed7a646ab3d431aed729f97f185f7c46cffe8cdfb0597f6" not yet present on node "dso202-gitops-worker", loading...
Image: "sarojsanyasi/dso202-backend:1.1" with ID "sha256:4439c41e801a3ec2aed7a646ab3d431aed729f97f185f7c46cffe8cdfb0597f6" not yet present on node "dso202-gitops-worker2", loading...
docker.io/sarojsanyasi/dso202-backend           1.0                  a79c445588905       58.6MB
docker.io/sarojsanyasi/dso202-backend           1.1                  96b3d67d780f6       62.2MB
docker.io/sarojsanyasi/dso202-db                1.0                  f1946bf28a518       117MB
docker.io/sarojsanyasi/dso202-frontend          1.0                  c3941f0f16274       28.8MB
docker.io/sarojsanyasi/dso202-frontend          1.1                  b66e32fd8c949       28.8MB
```

The images were only built and loaded locally; nothing was pushed to Docker Hub. Everything after this point follows Task 7 as written.

![1.1 images built and loaded](screenshots/task7-04-images-built-loaded.png)

### 7.2 Part A: frontend 1.1 in dev (steps 1 and 2)

Every change in Task 7 was made on a branch and merged through a pull request with squash merging, so each pull request is one commit on `main`.

```bash
git checkout -b release/frontend-1.1
sed -i '/^frontend:/,/nodePort/ s/tag: "1.0"/tag: "1.1"/' environments/dev/values.yaml environments/staging/values.yaml
git diff
git commit -q -am "Updating frontend to 1.1"
git push -u origin release/frontend-1.1
```

```text
diff --git a/environments/dev/values.yaml b/environments/dev/values.yaml
--- a/environments/dev/values.yaml
+++ b/environments/dev/values.yaml
@@ -24,6 +24,6 @@ backend:
 frontend:
   replicaCount: 1
   image:
-    tag: "1.0"
+    tag: "1.1"
   service:
     nodePort: 30080
diff --git a/environments/staging/values.yaml b/environments/staging/values.yaml
--- a/environments/staging/values.yaml
+++ b/environments/staging/values.yaml
@@ -24,6 +24,6 @@ backend:
 frontend:
   replicaCount: 1
   image:
-    tag: "1.0"
+    tag: "1.1"
   service:
     nodePort: 30081
```

![Frontend branch](screenshots/task7-05-frontend-branch.png)

![PR 1 created](screenshots/task7-06-pr1-created.png)

![PR 1 merged](screenshots/task7-07-pr1-merged.png)

```bash
git checkout main && git pull -q
git log --oneline -3
argocd app get tasktracker-dev --refresh > /dev/null
```

```text
4fdfd44 (HEAD -> main, origin/main) Updating frontend to 1.1 (#1)
23e6970 Adding task 6 screenshot
47400ff Adding task 6 evidence
```

![main after PR 1](screenshots/task7-08-main-after-pr1.png)

The staging values file changed too, but staging reads tag `v1.0.0`, so only dev deployed the new frontend. The Pod watch shows the rolling update and the smoke test running again:

```bash
kubectl get pods -n dso202-dev -w
```

```text
NAME                                   READY   STATUS      RESTARTS      AGE
backend-deployment-6ddcd5958b-tk9c7    1/1     Running     1 (23m ago)   9h
db-deployment-5779fcdd45-nx55s         1/1     Running     1 (23m ago)   9h
frontend-deployment-569d549cd-gdtpp    1/1     Running     1 (23m ago)   9h
tasktracker-smoke-test-bbgnv           0/1     Completed   0             9h
frontend-deployment-7cff866bcf-9hxwk   0/1     Pending     0             0s
frontend-deployment-7cff866bcf-9hxwk   0/1     Pending     0             0s
frontend-deployment-7cff866bcf-9hxwk   0/1     ContainerCreating   0             0s
frontend-deployment-7cff866bcf-9hxwk   0/1     ContainerCreating   0             2s
frontend-deployment-7cff866bcf-9hxwk   0/1     Running             0             2s
frontend-deployment-7cff866bcf-9hxwk   1/1     Running             0             8s
frontend-deployment-7cff866bcf-9hxwk   1/1     Running             0             8s
frontend-deployment-569d549cd-gdtpp    1/1     Terminating         1 (29m ago)   9h
frontend-deployment-569d549cd-gdtpp    1/1     Terminating         1 (29m ago)   9h
tasktracker-smoke-test-bbgnv           0/1     Completed           0             9h
tasktracker-smoke-test-bbgnv           0/1     Completed           0             9h
tasktracker-smoke-test-s95lb           0/1     Pending             0             0s
tasktracker-smoke-test-s95lb           0/1     Pending             0             0s
tasktracker-smoke-test-s95lb           0/1     ContainerCreating   0             0s
frontend-deployment-569d549cd-gdtpp    0/1     Completed           1 (29m ago)   9h
frontend-deployment-569d549cd-gdtpp    0/1     Completed           1 (29m ago)   9h
frontend-deployment-569d549cd-gdtpp    0/1     Completed           1 (29m ago)   9h
tasktracker-smoke-test-s95lb           0/1     ContainerCreating   0             2s
tasktracker-smoke-test-s95lb           1/1     Running             0             4s
tasktracker-smoke-test-s95lb           0/1     Completed           0             4s
tasktracker-smoke-test-s95lb           0/1     Completed           0             5s
tasktracker-smoke-test-s95lb           0/1     Completed           0             5s
tasktracker-smoke-test-s95lb           0/1     Completed           0             6s
tasktracker-smoke-test-s95lb           0/1     Completed           0             6s
```

The new frontend Pod became ready before the old one was stopped, so there was no gap, and the PostSync smoke test ran again and passed.

![Dev frontend rollout](screenshots/task7-09-dev-frontend-rollout.png)

The dev page header at `http://localhost:30080` now ends with "release 1.1" (the badge says backend unreachable only because port 8080 on my laptop was the Argo CD port forward).

![Dev release header](screenshots/task7-10-dev-release-header.png)

```bash
argocd app get tasktracker-dev | sed -n '1,20p'
argocd app history tasktracker-dev
kubectl get deployment frontend-deployment -n dso202-dev -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

```text
Name:               argocd/tasktracker-dev
Project:            dso202
Server:             https://kubernetes.default.svc
Namespace:          dso202-dev
URL:                https://localhost:8080/applications/tasktracker-dev
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Path:             charts/tasktracker
  Helm Values:      ../../environments/dev/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (4fdfd44)
Health Status:      Healthy

GROUP  KIND                   NAMESPACE   NAME                    STATUS     HEALTH   HOOK      MESSAGE
       ConfigMap              dso202-dev  task-tracker-config     Synced                        configmap/task-tracker-config unchanged
       PersistentVolumeClaim  dso202-dev  db-pvc                  Synced     Healthy            persistentvolumeclaim/db-pvc unchanged
       Service                dso202-dev  db-svc                  Synced     Healthy            service/db-svc unchanged
apps   Deployment             dso202-dev  db-deployment           Synced     Healthy            deployment.apps/db-deployment unchanged
SOURCE  https://github.com/Eyemusican/dso202-gitops.git
ID      DATE                           REVISION
0       2026-11-28 04:30:58 +0600 +06  main (bfc35fc)
1       2026-11-28 13:56:56 +0600 +06  main (4fdfd44)
sarojsanyasi/dso202-frontend:1.1
```

![Dev history](screenshots/task7-11-dev-history.png)

### 7.3 Part A: promotion to staging (step 3)

```bash
git checkout main && git pull -q
git tag -a v1.1.0 -m "Release: frontend 1.1"
git push origin v1.1.0
git checkout -b promote/staging-v1.1.0
sed -i 's/^    targetRevision: v1.0.0$/    targetRevision: v1.1.0/' argocd/applications/tasktracker-staging.yaml
git ls-remote --tags origin | grep v1
git diff
git commit -q -am "Promoting staging to v1.1.0"
git push -u origin promote/staging-v1.1.0
```

```text
cc1ac7ba53edcb5e54916831988876471ecac300        refs/tags/v1.0.0
77d54f53b44ac471ee62d13dc65d42ee7d6b105f        refs/tags/v1.0.0^{}
af2a8d2c4862b096ddab3e4751849901a9650bca        refs/tags/v1.1.0
4fdfd44483e0064d920af18ddd97e3fef2af23f7        refs/tags/v1.1.0^{}
diff --git a/argocd/applications/tasktracker-staging.yaml b/argocd/applications/tasktracker-staging.yaml
--- a/argocd/applications/tasktracker-staging.yaml
+++ b/argocd/applications/tasktracker-staging.yaml
@@ -26,7 +26,7 @@ spec:
     # A tag always resolves to the same commit, so this Application cannot
     # change meaning until a commit edits this line. Promotion to staging is
     # therefore a reviewed change to this value, followed by a manual sync.
-    targetRevision: v1.0.0
+    targetRevision: v1.1.0
     path: charts/tasktracker
     helm:
       releaseName: tasktracker
```

The tag `v1.1.0` points at `4fdfd44`, the commit that dev had proven.

![Tag and promotion branch](screenshots/task7-12-tag-and-promote-branch.png)

![PR 2 merged](screenshots/task7-13-pr2-merged.png)

After the merge the root updated the staging Application, but staging did not deploy:

```bash
argocd app get tasktracker-staging | sed -n '7,15p'
```

```text
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           v1.1.0
  Path:             charts/tasktracker
  Helm Values:      ../../environments/staging/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Manual
Sync Status:        OutOfSync from v1.1.0 (4fdfd44)
Health Status:      Healthy
```

![Staging OutOfSync](screenshots/task7-14-staging-outofsync.png)

The staging page at `http://localhost:8081` still had the old header without the release number:

![Staging old header](screenshots/task7-15-staging-old-header.png)

Then I synchronised staging by hand:

```bash
argocd app sync tasktracker-staging > /dev/null
argocd app get tasktracker-staging | sed -n '7,15p'
argocd app history tasktracker-staging
kubectl get deployment frontend-deployment -n dso202-staging -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

```text
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           v1.1.0
  Path:             charts/tasktracker
  Helm Values:      ../../environments/staging/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Manual
Sync Status:        Synced to v1.1.0 (4fdfd44)
Health Status:      Healthy

SOURCE  https://github.com/Eyemusican/dso202-gitops.git
ID      DATE                           REVISION
0       2026-11-28 04:45:44 +0600 +06  v1.0.0 (77d54f5)
1       2026-11-28 14:11:10 +0600 +06  v1.1.0 (4fdfd44)
sarojsanyasi/dso202-frontend:1.1
```

![Staging synced](screenshots/task7-16-staging-synced.png)

![Staging new header](screenshots/task7-17-staging-new-header.png)

### 7.4 Part B: the faulty backend release (steps 4 and 5)

```bash
git checkout -b release/backend-1.1
sed -i '/^backend:/,/^frontend:/ s/tag: "1.0"/tag: "1.1"/' environments/dev/values.yaml environments/staging/values.yaml
git commit -q -am "Updating backend to 1.1"
git push -u origin release/backend-1.1
git --no-pager diff main -- environments/
```

```text
diff --git a/environments/dev/values.yaml b/environments/dev/values.yaml
--- a/environments/dev/values.yaml
+++ b/environments/dev/values.yaml
@@ -19,7 +19,7 @@ database:
 backend:
   replicaCount: 1
   image:
-    tag: "1.0"
+    tag: "1.1"
 
 frontend:
   replicaCount: 1
diff --git a/environments/staging/values.yaml b/environments/staging/values.yaml
--- a/environments/staging/values.yaml
+++ b/environments/staging/values.yaml
@@ -19,7 +19,7 @@ database:
 backend:
   replicaCount: 1
   image:
-    tag: "1.0"
+    tag: "1.1"
 
 frontend:
   replicaCount: 1
```

![Backend branch](screenshots/task7-18-backend-branch.png)

![PR 3 merged](screenshots/task7-19-pr3-merged.png)

```bash
git checkout main && git pull -q
git log --oneline -3
echo "BAD COMMIT: $(git rev-parse --short HEAD)"
```

```text
378dfca (HEAD -> main, origin/main) Updating backend to 1.1 (#3)
bcd0cf8 Promoting staging to v1.1.0 (#2)
4fdfd44 (tag: v1.1.0) Updating frontend to 1.1 (#1)
BAD COMMIT: 378dfca
```

The bad commit is `378dfca`. Staging was not affected, because it reads tag `v1.1.0`.

![Bad commit](screenshots/task7-20-bad-commit.png)

I then only observed dev and did not intervene:

```bash
kubectl get pods -n dso202-dev -w
```

```text
NAME                                   READY   STATUS      RESTARTS      AGE
backend-deployment-6ddcd5958b-tk9c7    1/1     Running     1 (48m ago)   9h
db-deployment-5779fcdd45-nx55s         1/1     Running     1 (48m ago)   9h
frontend-deployment-7cff866bcf-9hxwk   1/1     Running     0             19m
tasktracker-smoke-test-s95lb           0/1     Completed   0             19m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Pending     0             0s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Pending     0             0s
backend-deployment-7c7d9f99b5-r6jq4    0/1     ContainerCreating   0             0s
backend-deployment-7c7d9f99b5-r6jq4    0/1     ContainerCreating   0             1s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Running             0             1s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error               0             3s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Running             1 (0s ago)    3s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error               1 (2s ago)    5s
backend-deployment-7c7d9f99b5-r6jq4    0/1     CrashLoopBackOff    1 (12s ago)   16s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Running             2 (12s ago)   16s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error               2 (13s ago)   17s
backend-deployment-7c7d9f99b5-r6jq4    0/1     CrashLoopBackOff    2 (29s ago)   46s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Running             3 (29s ago)   46s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error               3 (30s ago)   47s
backend-deployment-7c7d9f99b5-r6jq4    0/1     CrashLoopBackOff    3 (52s ago)   99s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Running             4 (52s ago)   99s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error               4 (54s ago)   101s
backend-deployment-7c7d9f99b5-r6jq4    0/1     CrashLoopBackOff    4 (67s ago)   2m48s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Running             5 (83s ago)   3m4s
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error               5 (85s ago)   3m6s
```

![Backend crash loop](screenshots/task7-21-backend-crashloop.png)

```bash
date
kubectl get pods -n dso202-dev
argocd app get tasktracker-dev | sed -n '12,14p;16,40p'
kubectl get applications -n argocd
kubectl get job -n dso202-dev
curl -s -o /dev/null -w "frontend http://localhost:30080 -> HTTP %{http_code}\n" http://localhost:30080/
```

```text
Sat Nov 28 14:23:38 +06 2026
NAME                                   READY   STATUS             RESTARTS       AGE
backend-deployment-6ddcd5958b-tk9c7    1/1     Running            1 (56m ago)    9h
backend-deployment-7c7d9f99b5-r6jq4    0/1     CrashLoopBackOff   5 (2m1s ago)   5m6s
db-deployment-5779fcdd45-nx55s         1/1     Running            1 (56m ago)    9h
frontend-deployment-7cff866bcf-9hxwk   1/1     Running            0              26m
tasktracker-smoke-test-s95lb           0/1     Completed          0              26m
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (378dfca)
Health Status:      Degraded
GROUP  KIND                   NAMESPACE   NAME                    STATUS  HEALTH    HOOK  MESSAGE
       ConfigMap              dso202-dev  task-tracker-config     Synced                  configmap/task-tracker-config unchanged
       PersistentVolumeClaim  dso202-dev  db-pvc                  Synced  Healthy         persistentvolumeclaim/db-pvc unchanged
       Service                dso202-dev  db-svc                  Synced  Healthy         service/db-svc unchanged
apps   Deployment             dso202-dev  db-deployment           Synced  Healthy         deployment.apps/db-deployment unchanged
       Service                dso202-dev  backend-svc             Synced  Healthy         service/backend-svc unchanged
apps   Deployment             dso202-dev  backend-deployment      Synced  Degraded        Deployment "backend-deployment" exceeded its progress deadline
       Service                dso202-dev  frontend-svc            Synced  Healthy         
apps   Deployment             dso202-dev  frontend-deployment     Synced  Healthy         
batch  Job                    dso202-dev  tasktracker-smoke-test          Healthy         
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Degraded
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Degraded
tasktracker-staging   Synced        Healthy
NAME                     STATUS     COMPLETIONS   DURATION   AGE
tasktracker-smoke-test   Complete   1/1           6s         26m
frontend http://localhost:30080 -> HTTP 200
```

My observations for step 5:

- **New backend Pod** (`7c7d9f99b5-r6jq4`): crash loop, 5 restarts, never ready.
- **Old backend Pod** (`6ddcd5958b-tk9c7`): still `1/1 Running`. The rolling update does not remove the old Pod until the new one is ready, so dev kept serving on backend 1.0.
- **Sync status and health:** `tasktracker-dev` is `Synced` to `378dfca` but `Degraded`, because the backend Deployment "exceeded its progress deadline" after 120 seconds (chart contract C6). The root also became `Degraded`, because the Application health check passes the child's health up. Staging stayed `Healthy`.
- **Smoke test:** it did not run. The Job is still the one from 26 minutes earlier, because a PostSync hook only runs after every resource of the sync is `Healthy`.
- **Frontend:** it still answered with HTTP 200.

![Observations](screenshots/task7-22-observations.png)

### 7.5 Diagnosis (step 6)

```bash
kubectl describe pod backend-deployment-7c7d9f99b5-r6jq4 -n dso202-dev | grep -E 'Image:|State:|Reason:|Exit Code:|Ready:|Restart Count:|DB_|BackOff'
```

```text
    Image:          sarojsanyasi/dso202-backend:1.1
    State:          Terminated
      Reason:       Error
      Exit Code:    1
    Last State:     Terminated
      Reason:       Error
      Exit Code:    1
    Ready:          False
    Restart Count:  6
      DB_HOST:      <set to the key 'DB_HOST' of config map 'task-tracker-config'>      Optional: false
      DB_PORT:      <set to the key 'DB_PORT' of config map 'task-tracker-config'>      Optional: false
      DB_NAME:      <set to the key 'DB_NAME' of config map 'task-tracker-config'>      Optional: false
      DB_USER:      <set to the key 'DB_USER' in secret 'tasktracker-credentials'>      Optional: false
      DB_PASSWORD:  <set to the key 'DB_PASSWORD' in secret 'tasktracker-credentials'>  Optional: false
  Warning  BackOff    54s (x9 over 6m39s)  kubelet            spec.containers{backend}: Back-off restarting failed container backend in pod backend-deployment-7c7d9f99b5-r6jq4_dso202-dev(8307c30e-9761-46bc-810f-5bab92f610c4)
```

The container exits by itself with code 1 about one second after it starts. The image is present on the node (it is not a pull problem) and there is no `OOMKilled` (it is not memory). The environment has five `DB_` variables and no `DB_POOL_SIZE`.

![Describe pod](screenshots/task7-23-describe-pod.png)

```bash
kubectl logs backend-deployment-7c7d9f99b5-r6jq4 -n dso202-dev --previous
```

```text
[config] missing required environment variable(s): DB_POOL_SIZE
[config] release 1.1 requires every database setting to be set explicitly
```

The exact line that states what the new image requires is `[config] missing required environment variable(s): DB_POOL_SIZE`.

![Pod logs](screenshots/task7-24-pod-logs.png)

### 7.6 Rollback attempt (step 7)

```bash
argocd app rollback tasktracker-dev
```

```text
{"level":"fatal","msg":"rpc error: code = FailedPrecondition desc = rollback cannot be initiated when auto-sync is enabled","time":"2026-11-28T14:26:22+06:00"}
```

![Rollback refused](screenshots/task7-25-rollback-refused.png)

### 7.7 Recovery through Git (step 8)

PR 3 was squash merged, so a normal `git revert` was enough (no `-m 1`):

```bash
git checkout -b revert/backend-1.1
git revert --no-edit 378dfca
git log --oneline -3
git --no-pager show --stat --format='%h %s' HEAD
git --no-pager diff main -- environments/
git push -u origin revert/backend-1.1
```

```text
17cad9b (HEAD -> revert/backend-1.1) Revert "Updating backend to 1.1 (#3)"
378dfca (origin/main, main) Updating backend to 1.1 (#3)
bcd0cf8 Promoting staging to v1.1.0 (#2)
17cad9b Revert "Updating backend to 1.1 (#3)"

 environments/dev/values.yaml     | 2 +-
 environments/staging/values.yaml | 2 +-
 2 files changed, 2 insertions(+), 2 deletions(-)
diff --git a/environments/dev/values.yaml b/environments/dev/values.yaml
--- a/environments/dev/values.yaml
+++ b/environments/dev/values.yaml
@@ -19,7 +19,7 @@ database:
 backend:
   replicaCount: 1
   image:
-    tag: "1.1"
+    tag: "1.0"
 
 frontend:
   replicaCount: 1
diff --git a/environments/staging/values.yaml b/environments/staging/values.yaml
--- a/environments/staging/values.yaml
+++ b/environments/staging/values.yaml
@@ -19,7 +19,7 @@ database:
 backend:
   replicaCount: 1
   image:
-    tag: "1.1"
+    tag: "1.0"
 
 frontend:
   replicaCount: 1
```

![Revert branch](screenshots/task7-26-revert-branch.png)

![PR 4 merged](screenshots/task7-27-pr4-merged.png)

```bash
git checkout main && git pull -q
git log --oneline -4
```

```text
bb6ced2 (HEAD -> main, origin/main) Revert "Updating backend to 1.1 (#3)" (#4)
378dfca Updating backend to 1.1 (#3)
bcd0cf8 Promoting staging to v1.1.0 (#2)
4fdfd44 (tag: v1.1.0) Updating frontend to 1.1 (#1)
```

The history now contains both the bad commit and its revert.

![main after the revert](screenshots/task7-28-main-after-revert.png)

```bash
kubectl get pods -n dso202-dev -w
```

```text
NAME                                   READY   STATUS             RESTARTS        AGE
backend-deployment-6ddcd5958b-tk9c7    1/1     Running            1 (60m ago)     9h
backend-deployment-7c7d9f99b5-r6jq4    0/1     CrashLoopBackOff   6 (3m40s ago)   9m30s
db-deployment-5779fcdd45-nx55s         1/1     Running            1 (60m ago)     9h
frontend-deployment-7cff866bcf-9hxwk   1/1     Running            0               31m
tasktracker-smoke-test-s95lb           0/1     Completed          0               31m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Running            7 (5m12s ago)   11m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error              7 (5m14s ago)   11m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Terminating        7 (5m21s ago)   11m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Terminating        7 (5m21s ago)   11m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error              7 (5m22s ago)   11m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error              7 (5m22s ago)   11m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error              7 (5m22s ago)   11m
backend-deployment-7c7d9f99b5-r6jq4    0/1     Error              7 (5m22s ago)   11m
tasktracker-smoke-test-s95lb           0/1     Completed          0               32m
tasktracker-smoke-test-s95lb           0/1     Completed          0               32m
tasktracker-smoke-test-bsfmb           0/1     Pending            0               0s
tasktracker-smoke-test-bsfmb           0/1     Pending            0               0s
tasktracker-smoke-test-bsfmb           0/1     ContainerCreating   0               0s
tasktracker-smoke-test-bsfmb           0/1     ContainerCreating   0               2s
tasktracker-smoke-test-bsfmb           1/1     Running             0               3s
tasktracker-smoke-test-bsfmb           0/1     Completed           0               4s
tasktracker-smoke-test-bsfmb           0/1     Completed           0               5s
tasktracker-smoke-test-bsfmb           0/1     Completed           0               5s
tasktracker-smoke-test-bsfmb           0/1     Completed           0               6s
tasktracker-smoke-test-bsfmb           0/1     Completed           0               6s
```

The crashing Pod was removed, the old backend Pod kept running the whole time, and the smoke test ran again and passed.

![Dev recovered (watch)](screenshots/task7-29-dev-recovered-watch.png)

```bash
argocd app get tasktracker-dev | sed -n '12,14p'
kubectl get applications -n argocd
kubectl get deployment backend-deployment -n dso202-dev -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
kubectl get pods -n dso202-dev
argocd app history tasktracker-dev
```

```text
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (bb6ced2)
Health Status:      Healthy
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
sarojsanyasi/dso202-backend:1.0
NAME                                   READY   STATUS      RESTARTS      AGE
backend-deployment-6ddcd5958b-tk9c7    1/1     Running     1 (64m ago)   10h
db-deployment-5779fcdd45-nx55s         1/1     Running     1 (64m ago)   10h
frontend-deployment-7cff866bcf-9hxwk   1/1     Running     0             35m
tasktracker-smoke-test-bsfmb           0/1     Completed   0             2m28s
SOURCE  https://github.com/Eyemusican/dso202-gitops.git
ID      DATE                           REVISION
0       2026-11-28 04:30:58 +0600 +06  main (bfc35fc)
1       2026-11-28 13:56:56 +0600 +06  main (4fdfd44)
2       2026-11-28 14:29:54 +0600 +06  main (bb6ced2)
```

Dev is `Healthy` again on the baseline backend `1.0`. The bad commit `378dfca` does not appear in the history at all, because Argo CD only records syncs that completed successfully, and that rollout never became healthy.

![Dev recovered](screenshots/task7-30-dev-recovered.png)

### 7.8 Fix forward (step 9)

I set the backend tag to `1.1` again and supplied the setting the log asked for as a value, through `backend.extraEnv` (chart contract C2), in both values files. No template was changed.

```bash
git checkout -b fix/backend-1.1-pool-size
# backend tag back to "1.1" and extraEnv with DB_POOL_SIZE added in both values files
git --no-pager diff -- environments/
helm template tasktracker charts/tasktracker -f environments/dev/values.yaml | grep -A1 'name: DB_POOL_SIZE'
git commit -q -am "Fixing backend 1.1 config"
git push -u origin fix/backend-1.1-pool-size
```

```text
diff --git a/environments/dev/values.yaml b/environments/dev/values.yaml
--- a/environments/dev/values.yaml
+++ b/environments/dev/values.yaml
@@ -19,7 +19,13 @@ database:
 backend:
   replicaCount: 1
   image:
-    tag: "1.0"
+    tag: "1.1"
+  # Backend 1.1 stops at start-up without DB_POOL_SIZE (Task 7 diagnosis:
+  # "[config] missing required environment variable(s): DB_POOL_SIZE").
+  # Supplied as a value through extraEnv (chart contract C2), no template change.
+  extraEnv:
+    - name: DB_POOL_SIZE
+      value: "5"
 
 frontend:
   replicaCount: 1
diff --git a/environments/staging/values.yaml b/environments/staging/values.yaml
--- a/environments/staging/values.yaml
+++ b/environments/staging/values.yaml
@@ -19,7 +19,13 @@ database:
 backend:
   replicaCount: 1
   image:
-    tag: "1.0"
+    tag: "1.1"
+  # Backend 1.1 stops at start-up without DB_POOL_SIZE (Task 7 diagnosis:
+  # "[config] missing required environment variable(s): DB_POOL_SIZE").
+  # Supplied as a value through extraEnv (chart contract C2), no template change.
+  extraEnv:
+    - name: DB_POOL_SIZE
+      value: "5"
 
 frontend:
   replicaCount: 1
            - name: DB_POOL_SIZE
              value: "5"
```

`helm template` shows that the value ends up in the backend container's environment.

![Fix branch](screenshots/task7-31-fix-branch.png)

![PR 5 merged](screenshots/task7-32-pr5-merged.png)

```bash
git checkout main && git pull -q
git log --oneline -3
```

```text
9748c94 (HEAD -> main, origin/main) Fixing backend 1.1 config (#5)
bb6ced2 Revert "Updating backend to 1.1 (#3)" (#4)
378dfca Updating backend to 1.1 (#3)
```

![main after the fix](screenshots/task7-33-main-after-fix.png)

```bash
kubectl get pods -n dso202-dev -w
```

```text
NAME                                   READY   STATUS      RESTARTS      AGE
backend-deployment-6ddcd5958b-tk9c7    1/1     Running     1 (66m ago)   10h
db-deployment-5779fcdd45-nx55s         1/1     Running     1 (66m ago)   10h
frontend-deployment-7cff866bcf-9hxwk   1/1     Running     0             37m
tasktracker-smoke-test-bsfmb           0/1     Completed   0             4m14s
backend-deployment-76f59bf7cd-fct2h    0/1     Pending     0             0s
backend-deployment-76f59bf7cd-fct2h    0/1     Pending     0             0s
backend-deployment-76f59bf7cd-fct2h    0/1     ContainerCreating   0             0s
backend-deployment-76f59bf7cd-fct2h    0/1     ContainerCreating   0             1s
backend-deployment-76f59bf7cd-fct2h    0/1     Running             0             1s
backend-deployment-76f59bf7cd-fct2h    1/1     Running             0             7s
backend-deployment-76f59bf7cd-fct2h    1/1     Running             0             7s
backend-deployment-6ddcd5958b-tk9c7    1/1     Terminating         1 (68m ago)   10h
backend-deployment-6ddcd5958b-tk9c7    1/1     Terminating         1 (68m ago)   10h
tasktracker-smoke-test-bsfmb           0/1     Completed           0             5m50s
tasktracker-smoke-test-bsfmb           0/1     Completed           0             5m50s
tasktracker-smoke-test-tjxtv           0/1     Pending             0             0s
tasktracker-smoke-test-tjxtv           0/1     Pending             0             0s
tasktracker-smoke-test-tjxtv           0/1     ContainerCreating   0             0s
tasktracker-smoke-test-tjxtv           0/1     ContainerCreating   0             2s
tasktracker-smoke-test-tjxtv           1/1     Running             0             3s
tasktracker-smoke-test-tjxtv           0/1     Completed           0             5s
tasktracker-smoke-test-tjxtv           0/1     Completed           0             6s
tasktracker-smoke-test-tjxtv           0/1     Completed           0             6s
tasktracker-smoke-test-tjxtv           0/1     Completed           0             7s
backend-deployment-6ddcd5958b-tk9c7    0/1     Error               1 (68m ago)   10h
backend-deployment-6ddcd5958b-tk9c7    0/1     Error               1 (68m ago)   10h
backend-deployment-6ddcd5958b-tk9c7    0/1     Error               1 (68m ago)   10h
backend-deployment-6ddcd5958b-tk9c7    0/1     Error               1 (68m ago)   10h
```

This time the new backend Pod became ready in 7 seconds, the old Pod was then stopped (the `Error` lines at the end are only the old container being shut down), and the smoke test passed.

![Fix forward watch](screenshots/task7-34-fix-forward-watch.png)

```bash
argocd app get tasktracker-dev | sed -n '12,14p'
kubectl get applications -n argocd | grep -E 'NAME|tasktracker|root'
kubectl get deployment backend-deployment -n dso202-dev -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
kubectl logs deployment/backend-deployment -n dso202-dev
kubectl logs job/tasktracker-smoke-test -n dso202-dev | cut -c1-120
```

```text
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (9748c94)
Health Status:      Healthy
NAME                  SYNC STATUS   HEALTH STATUS
root                  Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
sarojsanyasi/dso202-backend:1.1
[db] connected
[server] listening on :8080
[{"id":1,"title":"Set up kind cluster","description":"Bring up the local cluster from Practical 1","status":"done","crea
```

![Dev fixed](screenshots/task7-35-dev-fixed.png)

### 7.9 Promotion of the fixed release (step 10)

```bash
git checkout main && git pull -q
git tag -a v1.2.0 -m "Release: backend 1.1 with DB_POOL_SIZE"
git push origin v1.2.0
git checkout -b promote/staging-v1.2.0
sed -i 's/^    targetRevision: v1.1.0$/    targetRevision: v1.2.0/' argocd/applications/tasktracker-staging.yaml
git ls-remote --tags origin | grep -v '\^{}'
git --no-pager diff
git commit -q -am "Promoting staging to v1.2.0"
git push -u origin promote/staging-v1.2.0
```

```text
cc1ac7ba53edcb5e54916831988876471ecac300        refs/tags/v1.0.0
af2a8d2c4862b096ddab3e4751849901a9650bca        refs/tags/v1.1.0
cee9155f295cd9f579ce1116e94bd4f9caef6928        refs/tags/v1.2.0
diff --git a/argocd/applications/tasktracker-staging.yaml b/argocd/applications/tasktracker-staging.yaml
--- a/argocd/applications/tasktracker-staging.yaml
+++ b/argocd/applications/tasktracker-staging.yaml
@@ -26,7 +26,7 @@ spec:
     # A tag always resolves to the same commit, so this Application cannot
     # change meaning until a commit edits this line. Promotion to staging is
     # therefore a reviewed change to this value, followed by a manual sync.
-    targetRevision: v1.1.0
+    targetRevision: v1.2.0
     path: charts/tasktracker
     helm:
       releaseName: tasktracker
```

![Tag v1.2.0 and promotion branch](screenshots/task7-36-tag-v1.2.0-promote.png)

![PR 6 merged](screenshots/task7-37-pr6-merged.png)

```bash
argocd app get tasktracker-staging | sed -n '7,15p'
```

```text
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           v1.2.0
  Path:             charts/tasktracker
  Helm Values:      ../../environments/staging/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Manual
Sync Status:        OutOfSync from v1.2.0 (9748c94)
Health Status:      Healthy
```

![Staging OutOfSync on v1.2.0](screenshots/task7-38-staging-outofsync-v1.2.0.png)

```bash
argocd app sync tasktracker-staging > /dev/null
argocd app get tasktracker-staging | sed -n '13,15p'
kubectl get deployment backend-deployment -n dso202-staging -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
kubectl get pods -n dso202-staging
argocd app history tasktracker-staging
```

```text
Sync Status:        Synced to v1.2.0 (9748c94)
Health Status:      Healthy

sarojsanyasi/dso202-backend:1.1
NAME                                   READY   STATUS        RESTARTS      AGE
backend-deployment-6b44979fdb-4z7r2    1/1     Terminating   1 (74m ago)   9h
backend-deployment-6bc678cb86-9h4qt    1/1     Running       0             18s
db-deployment-7f5d89fc45-pnb48         1/1     Running       1 (74m ago)   9h
frontend-deployment-78d878bc79-r9sr8   1/1     Running       0             30m
tasktracker-smoke-test-whbzz           0/1     Completed     0             9s
SOURCE  https://github.com/Eyemusican/dso202-gitops.git
ID      DATE                           REVISION
0       2026-11-28 04:45:44 +0600 +06  v1.0.0 (77d54f5)
1       2026-11-28 14:11:10 +0600 +06  v1.1.0 (4fdfd44)
2       2026-11-28 14:41:45 +0600 +06  v1.2.0 (9748c94)
```

Staging went from `v1.0.0` to `v1.1.0` to `v1.2.0`. The faulty commit `378dfca` is not in its history, so staging never ran the faulty backend: that commit was never tagged, and staging only follows tags.

![Staging on v1.2.0](screenshots/task7-39-staging-v1.2.0.png)

### 7.10 Pull request list and history

| PR | Title | Merged as |
| --- | --- | --- |
| #1 | Release frontend 1.1 | `4fdfd44` (tag `v1.1.0`) |
| #2 | Promote staging to v1.1.0 | `bcd0cf8` |
| #3 | Release backend 1.1 | `378dfca` (the bad commit) |
| #4 | Revert backend 1.1 | `bb6ced2` |
| #5 | Fix forward backend 1.1 | `9748c94` (tag `v1.2.0`) |
| #6 | Promote staging to v1.2.0 | `79f7240` |

![Pull request list](screenshots/task7-40-pr-list.png)

```bash
git log --oneline --graph --decorate -n 15
```

```text
* 79f7240 (HEAD -> main, origin/main) Promoting staging to v1.2.0 (#6)
* 9748c94 (tag: v1.2.0) Fixing backend 1.1 config (#5)
* bb6ced2 Revert "Updating backend to 1.1 (#3)" (#4)
* 378dfca Updating backend to 1.1 (#3)
* bcd0cf8 Promoting staging to v1.1.0 (#2)
* 4fdfd44 (tag: v1.1.0) Updating frontend to 1.1 (#1)
* 23e6970 Adding task 6 screenshot
* 47400ff Adding task 6 evidence
* d3b3eb4 Updating dso202 project
* acdfdcd Updating reviewer rbac
* e9e656f Adding task 5 evidence
* bfc35fc Adding tasktracker apps
* 77d54f5 (tag: v1.0.0) Adding smoke test
* d4d17f7 Adding task 4 evidence
* 9b8dd31 Updating sealed credentials
```

![Git log](screenshots/task7-41-git-log.png)

### 7.11 Q5

**Why is `argocd app rollback` refused here, what is the equivalent operation in a GitOps workflow, and why is `git revert` preferred to deleting the bad commit from history?**

`argocd app rollback` deploys an older revision from the Application's history straight to the cluster. It does not change Git. With automated sync, that cannot last. Argo CD would see that the cluster no longer matches `main` and sync the bad commit straight back. So Argo CD refuses a rollback while auto sync is enabled. That is exactly the message I got: `rollback cannot be initiated when auto-sync is enabled`. The only way to roll back would be to switch off automated sync first. But then Git would no longer describe what is running.

The GitOps equivalent is to change the desired state in Git. I revert the bad commit on a branch, review it in a pull request, and merge it. Argo CD then pulls the reverted state, and the cluster goes back to the old version by itself, as in step 8. The rollback is a normal commit, so it is reviewed, recorded, and can itself be undone.

`git revert` is preferred to deleting the commit, because it adds a new commit instead of rewriting history. Deleting the bad commit would need a force push to `main`. That changes the history that everyone else and Argo CD already have. It can break other people's clones and branches, and it removes the record of what went wrong. With a revert, the history keeps both the bad change (`378dfca`) and its undo (`bb6ced2`). So anyone can see what was deployed, when, and how it was fixed. This is the "versioned and immutable" principle.

---

## Task 8: Drift Drills

Each drill follows the same order: prediction, action, observation, restore. The watch was always started in a second terminal before the change, so the reaction is captured. Drills 1 and 2 change the cluster with `kubectl` on purpose (the only `kubectl` changes to workloads after bootstrap, as the brief allows). Drills 3 and 4 are commits pushed directly to `main`, as the brief says.

### 8.1 Drill 1: manual scale in dev (self heal)

**Prediction.** Dev has automated sync with self heal, and Git says the backend has 1 replica. If I scale it to 3 with kubectl, Kubernetes will briefly start 2 extra Pods. Argo CD will then see that the live Deployment no longer matches Git, mark the app OutOfSync, and self heal will set it back to 1 within a few seconds. The extra Pods will be terminated, and the app will end up Synced and Healthy again without me doing anything.

**Starting state:**

```bash
date
argocd app get tasktracker-dev | sed -n '12,14p'
kubectl get deployment backend-deployment -n dso202-dev
grep -A1 '^backend:' environments/dev/values.yaml
```

```text
Sat Nov 28 14:52:40 +06 2026
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (79f7240)
Health Status:      Healthy
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
backend-deployment   1/1     1            1           10h
backend:
  replicaCount: 1
```

![Drill 1 start](screenshots/task8-01-drill1-start.png)

**Action** (watch `kubectl get pods -n dso202-dev -w` already running in a second terminal):

```bash
date
kubectl scale deployment backend-deployment -n dso202-dev --replicas=3
sleep 5
argocd app get tasktracker-dev | sed -n '12,14p'
kubectl get deployment backend-deployment -n dso202-dev
```

```text
Sat Nov 28 14:53:53 +06 2026
deployment.apps/backend-deployment scaled
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (79f7240)
Health Status:      Healthy
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
backend-deployment   1/3     3            1           10h
```

Five seconds after the scale, Argo CD had not reacted yet. The watch shows what happened next: two new Pods (`jcdlb` and `f4ck6`) started and became ready after 7 seconds, then two backend Pods were terminated (the original `fct2h` and `f4ck6`), and the PostSync smoke test ran again (`8rk7g`), because a self heal is a normal sync and runs the hooks.

![Drill 1 watch](screenshots/task8-02-drill1-watch.png)

**Observation:**

```bash
date
argocd app get tasktracker-dev | sed -n '12,14p'
kubectl get deployment backend-deployment -n dso202-dev
kubectl get pods -n dso202-dev
```

```text
Sat Nov 28 14:55:43 +06 2026
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (ae80af8)
Health Status:      Healthy
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
backend-deployment   1/1     1            1           10h
NAME                                   READY   STATUS      RESTARTS      AGE
backend-deployment-76f59bf7cd-jcdlb    1/1     Running     0             111s
db-deployment-5779fcdd45-nx55s         1/1     Running     1 (88m ago)   10h
frontend-deployment-7cff866bcf-9hxwk   1/1     Running     0             59m
tasktracker-smoke-test-8rk7g           0/1     Completed   0             89s
```

![Drill 1 restored](screenshots/task8-03-drill1-restored.png)

The events show that Argo CD did this, not Kubernetes on its own:

```bash
kubectl describe deployment backend-deployment -n dso202-dev | grep -A10 '^Events'
kubectl get events -n argocd --field-selector involvedObject.name=tasktracker-dev --sort-by=.lastTimestamp | tail -5
```

```text
Events:
  Type    Reason             Age    From                   Message
  ----    ------             ----   ----                   -------
  Normal  ScalingReplicaSet  37m    deployment-controller  Scaled up replica set backend-deployment-7c7d9f99b5 from 0 to 1
  Normal  ScalingReplicaSet  26m    deployment-controller  Scaled down replica set backend-deployment-7c7d9f99b5 from 1 to 0
  Normal  ScalingReplicaSet  20m    deployment-controller  Scaled up replica set backend-deployment-76f59bf7cd from 0 to 1
  Normal  ScalingReplicaSet  20m    deployment-controller  Scaled down replica set backend-deployment-6ddcd5958b from 1 to 0
  Normal  ScalingReplicaSet  2m22s  deployment-controller  Scaled up replica set backend-deployment-76f59bf7cd from 1 to 3
  Normal  ScalingReplicaSet  2m5s   deployment-controller  Scaled down replica set backend-deployment-76f59bf7cd from 3 to 1
2m8s        Normal    ResourceUpdated      application/tasktracker-dev   Updated sync status: Synced -> OutOfSync
2m5s        Normal    ResourceUpdated      application/tasktracker-dev   Updated sync status: OutOfSync -> Synced
2m5s        Normal    ResourceUpdated      application/tasktracker-dev   Updated health status: Healthy -> Progressing
2m5s        Normal    ResourceUpdated      application/tasktracker-dev   Updated health status: Progressing -> Healthy
114s        Normal    OperationCompleted   application/tasktracker-dev   Sync operation to ae80af8b47a9ad35859787a5bbe97a558847a01e succeeded
```

| Time (ago) | What happened |
| --- | --- |
| 2m22s | my `kubectl scale`: 1 to 3 |
| 2m8s | Argo CD detected the drift: Synced to OutOfSync |
| 2m5s | self heal scaled back: 3 to 1, OutOfSync to Synced |
| 114s | sync operation succeeded, then the smoke test ran |

![Drill 1 events](screenshots/task8-04-drill1-events.png)

**Restore.** Nothing to do: self heal had already restored the state from Git about 17 seconds after my change. (The revision moved from `79f7240` to `ae80af8` because Argo CD picked up my Task 7 evidence commit in the same sync; that commit only changed `docs/`.)

**Result.** My prediction held: the change was reverted about 17 seconds later without any action from me, because `tasktracker-dev` has `automated` sync with `selfHeal: true` (Listing 14), so Git is the source of truth and any live change that differs from it is undone.

### 8.2 Drill 2: the same change in staging (manual sync)

**Prediction.** Staging has no automated sync, so nothing will undo my change. After I scale the staging backend to 3, all 3 Pods will stay running. Argo CD will only report the drift: the app will go OutOfSync while staying Healthy, and `argocd app diff` will show `replicas: 1` in Git against 3 live. The drift will only go away when I sync staging by hand, which sets it back to 1.

**Starting state:**

```bash
date
argocd app get tasktracker-staging | sed -n '12,14p'
kubectl get deployment backend-deployment -n dso202-staging
```

```text
Sat Nov 28 14:56:54 +06 2026
Sync Policy:        Manual
Sync Status:        Synced to v1.2.0 (9748c94)
Health Status:      Healthy
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
backend-deployment   1/1     1            1           10h
```

![Drill 2 start](screenshots/task8-05-drill2-start.png)

**Action** (watch `kubectl get pods -n dso202-staging -w` already running):

```bash
date
kubectl scale deployment backend-deployment -n dso202-staging --replicas=3
sleep 60
argocd app get tasktracker-staging --refresh | sed -n '12,14p'
kubectl get deployment backend-deployment -n dso202-staging
```

```text
Sat Nov 28 14:57:49 +06 2026
deployment.apps/backend-deployment scaled
Sync Policy:        Manual
Sync Status:        OutOfSync from v1.2.0 (9748c94)
Health Status:      Healthy
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
backend-deployment   3/3     3            3           10h
```

A full minute later staging was still running 3 backends and was only reported as OutOfSync.

![Drill 2 OutOfSync](screenshots/task8-06-drill2-outofsync.png)

The watch shows the two extra Pods (`hbsfl` and `lr5zx`) reaching Running, and nothing being terminated:

![Drill 2 watch](screenshots/task8-07-drill2-watch.png)

**Observation, the diff:**

```bash
argocd app diff tasktracker-staging
```

```text
===== apps/Deployment dso202-staging/backend-deployment ======
207c207
<   replicas: 3
---
>   replicas: 1
```

The `<` line is the live cluster and the `>` line is Git. The replica count is the only difference.

![Drill 2 diff](screenshots/task8-08-drill2-diff.png)

**Restore** with a manual sync:

```bash
date
argocd app sync tasktracker-staging > /dev/null
argocd app get tasktracker-staging | sed -n '12,14p'
kubectl get deployment backend-deployment -n dso202-staging
argocd app diff tasktracker-staging; echo "diff exit code: $?"
```

```text
Sat Nov 28 15:02:07 +06 2026
Sync Policy:        Manual
Sync Status:        Synced to v1.2.0 (9748c94)
Health Status:      Healthy
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
backend-deployment   1/1     1            1           10h
diff exit code: 0
```

![Drill 2 restored](screenshots/task8-09-drill2-restored.png)

The watch shows two backend Pods terminated (the `Error` lines are only those containers shutting down) and the smoke test running again:

![Drill 2 restore watch](screenshots/task8-10-drill2-restore-watch.png)

The smoke test ran twice because I ran the sync command twice, at 15:01:42 and again at 15:02:21. The second sync had nothing left to change, but a PostSync hook runs on every sync:

```bash
argocd app history tasktracker-staging
kubectl get events -n argocd --field-selector involvedObject.name=tasktracker-staging --sort-by=.lastTimestamp | tail -8
```

```text
SOURCE  https://github.com/Eyemusican/dso202-gitops.git
ID      DATE                           REVISION
0       2026-11-28 04:45:44 +0600 +06  v1.0.0 (77d54f5)
1       2026-11-28 14:11:10 +0600 +06  v1.1.0 (4fdfd44)
2       2026-11-28 14:41:45 +0600 +06  v1.2.0 (9748c94)
3       2026-11-28 15:01:42 +0600 +06  v1.2.0 (9748c94)
4       2026-11-28 15:02:21 +0600 +06  v1.2.0 (9748c94)
6m19s       Normal   ResourceUpdated      application/tasktracker-staging   Updated health status: Progressing -> Healthy
2m46s       Normal   OperationStarted     application/tasktracker-staging   admin initiated sync to v1.2.0 (9748c942ae646591982897a4e76d679103696629)
2m43s       Normal   ResourceUpdated      application/tasktracker-staging   Updated sync status: OutOfSync -> Synced
2m43s       Normal   ResourceUpdated      application/tasktracker-staging   Updated health status: Healthy -> Progressing
2m43s       Normal   ResourceUpdated      application/tasktracker-staging   Updated health status: Progressing -> Healthy
2m33s       Normal   OperationCompleted   application/tasktracker-staging   Sync operation to 9748c942ae646591982897a4e76d679103696629 succeeded
2m7s        Normal   OperationStarted     application/tasktracker-staging   admin initiated sync to v1.2.0 (9748c942ae646591982897a4e76d679103696629)
114s        Normal   OperationCompleted   application/tasktracker-staging   Sync operation to 9748c942ae646591982897a4e76d679103696629 succeeded
```

Both syncs were started by `admin`, so they were mine, and there was no sync between my scale at 14:57 and my first manual sync at 15:01.

![Drill 2 history](screenshots/task8-11-drill2-history.png)

**Result.** My prediction held: staging kept 3 replicas and only reported the drift until I synced it by hand, because `tasktracker-staging` has no `automated` sync policy (Listing 15), so Argo CD detects drift there but never corrects it on its own.

### 8.3 Drill 3: removing a file prunes the object

**Prediction.** `platform-dev` syncs `platform/dev` with automated sync and `prune: true`. When I push the new file, Argo CD will create the `prune-drill` ConfigMap in `dso202-dev`. When I remove the file with `git rm` and push, the ConfigMap will no longer be in Git, so prune will delete it from the cluster without any kubectl command from me.

**Starting state** (watch `kubectl get configmap -n dso202-dev -w` running):

```bash
date
argocd app get platform-dev | sed -n '1,14p'
kubectl get configmap prune-drill -n dso202-dev
```

```text
Sat Nov 28 15:07:00 +06 2026
Name:               argocd/platform-dev
Project:            platform
Server:             https://kubernetes.default.svc
Namespace:          dso202-dev
URL:                https://localhost:8080/applications/platform-dev
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Path:             platform/dev
SyncWindow:         Sync Allowed
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (ae80af8)
Health Status:      Healthy

Error from server (NotFound): configmaps "prune-drill" not found
```

![Drill 3 start](screenshots/task8-12-drill3-start.png)

**Action 1: add Listing 16.** I saved Listing 16 as `platform/dev/prune-drill.yaml`, committed and pushed it to `main`. `--refresh` only makes Argo CD read Git now instead of waiting for the next poll.

```bash
git add platform/dev/prune-drill.yaml
git commit -q -m "Adding prune drill"
git push -q
git log --oneline -1
argocd app get platform-dev --refresh > /dev/null
sleep 10
date
kubectl get configmap prune-drill -n dso202-dev
argocd app get platform-dev | sed -n '12,14p'
```

```text
7c3c5ea (HEAD -> main, origin/main) Adding prune drill
Sat Nov 28 15:08:23 +06 2026
NAME          DATA   AGE
prune-drill   1      10s
Sync Status:        Synced to main (7c3c5ea)
Health Status:      Healthy
```

![Drill 3 added](screenshots/task8-13-drill3-added.png)

![Drill 3 added watch](screenshots/task8-14-drill3-added-watch.png)

**Action 2: remove the file from Git.**

```bash
git rm -q platform/dev/prune-drill.yaml
git commit -q -m "Removing prune drill"
git push -q
git log --oneline -2
argocd app get platform-dev --refresh > /dev/null
sleep 10
date
kubectl get configmap prune-drill -n dso202-dev
argocd app get platform-dev | sed -n '12,14p'
```

```text
fad9eb0 (HEAD -> main, origin/main) Removing prune drill
7c3c5ea Adding prune drill
Sat Nov 28 15:12:33 +06 2026
Error from server (NotFound): configmaps "prune-drill" not found
Sync Status:        Synced to main (fad9eb0)
Health Status:      Healthy
```

![Drill 3 pruned](screenshots/task8-15-drill3-pruned.png)

In the watch, the last two `prune-drill` lines at `4m10s` are the delete event (a plain `-w` prints the object one last time when it is deleted). The ConfigMap lived for 4 minutes 10 seconds, from the first commit until the prune after the second.

![Drill 3 pruned watch](screenshots/task8-16-drill3-pruned-watch.png)

**Restore.** Nothing to restore: the file is gone from Git and the object is gone from the cluster, so the repository is back to where it was before the drill.

**The namespace is protected.** The namespace manifest from Listing 11 (`platform/dev/namespace.yaml`) carries the annotation `argocd.argoproj.io/sync-options: Prune=false`. If that file were deleted from Git, prune would skip the namespace and leave it in the cluster, and Argo CD would only report it as an extra resource that needs pruning. This matters because deleting a namespace deletes everything inside it, including the database PVC and the sealed credentials, so one wrong `git rm` or a bad refactor of the folder could otherwise wipe the whole environment. As the brief says, I did not test this.

**Result.** My prediction held: the ConfigMap was created when the file was added and deleted when the file was removed, without any kubectl from me, because `platform-dev` has `automated` sync with `prune: true` (Listing 10), so Argo CD deletes any object it manages that is no longer in Git.

### 8.4 Drill 4: the project rejects a resource it does not permit

**Prediction.** The `dso202` project only permits Deployment, Service, ConfigMap, PersistentVolumeClaim, Job, ReplicaSet and Pod, and not ResourceQuota. When I push Listing 17 to `main`, dev's automated sync will render the chart with the quota, and Argo CD will refuse the whole sync before applying anything, with a "not permitted in project" message. Dev will show OutOfSync with a sync error, but the running Pods will stay untouched and Healthy. Staging won't be affected at all, because it reads the tag `v1.2.0`, and that commit doesn't contain the file. Reverting the commit will remove the quota from Git, and dev will go back to Synced.

**Starting state** (watch `kubectl get applications -n argocd -w` running):

```bash
date
kubectl get applications -n argocd
grep -A12 'namespaceResourceWhitelist' argocd/projects/dso202.yaml
```

```text
Sat Nov 28 15:14:15 +06 2026
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
  namespaceResourceWhitelist:
    - group: apps
      kind: Deployment
    - group: ""
      kind: Service
    - group: ""
      kind: ConfigMap
    # Added: the chart keeps the PostgreSQL data in db-pvc (templates/db-pvc.yaml).
    - group: ""
      kind: PersistentVolumeClaim
    - group: batch
      kind: Job
    # Added in Task 6: the chart does not render these two kinds; Kubernetes
```

The list continues with ReplicaSet and Pod (Task 6). ResourceQuota is not in it.

![Drill 4 start](screenshots/task8-17-drill4-start.png)

**Action.** I saved Listing 17 as `charts/tasktracker/templates/drill-quota.yaml`, committed and pushed it to `main`:

```bash
git add charts/tasktracker/templates/drill-quota.yaml
git commit -q -m "Adding drill quota"
git push -q
git log --oneline -1
argocd app get tasktracker-dev --refresh > /dev/null
sleep 15
date
argocd app get tasktracker-dev
```

```text
8ef2a3e (HEAD -> main, origin/main) Adding drill quota
Sat Nov 28 15:15:20 +06 2026
Name:               argocd/tasktracker-dev
Project:            dso202
Server:             https://kubernetes.default.svc
Namespace:          dso202-dev
URL:                https://localhost:8080/applications/tasktracker-dev
Source:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Path:             charts/tasktracker
  Helm Values:      ../../environments/dev/values.yaml
SyncWindow:         Sync Allowed
Sync Policy:        Automated (Prune)
Sync Status:        OutOfSync from main (8ef2a3e)
Health Status:      Healthy

GROUP  KIND                   NAMESPACE   NAME                    STATUS   HEALTH   HOOK  MESSAGE
       ResourceQuota          dso202-dev  drill-quota             Unknown  Missing        resource :ResourceQuota is not permitted in project dso202
       ConfigMap              dso202-dev  task-tracker-config     Synced                  
       PersistentVolumeClaim  dso202-dev  db-pvc                  Synced   Healthy        
       Service                dso202-dev  backend-svc             Synced   Healthy        
       Service                dso202-dev  db-svc                  Synced   Healthy        
       Service                dso202-dev  frontend-svc            Synced   Healthy        
apps   Deployment             dso202-dev  backend-deployment      Synced   Healthy        
apps   Deployment             dso202-dev  db-deployment           Synced   Healthy        
apps   Deployment             dso202-dev  frontend-deployment     Synced   Healthy        
batch  Job                    dso202-dev  tasktracker-smoke-test           Healthy        
```

The exact message is:

```text
resource :ResourceQuota is not permitted in project dso202
```

![Drill 4 refused](screenshots/task8-18-drill4-refused.png)

**Observation, staging and the cluster:**

```bash
date
kubectl get applications -n argocd
kubectl get resourcequota drill-quota -n dso202-dev
argocd app get tasktracker-staging | sed -n '12,14p'
echo "--- drill-quota.yaml on main:";   git ls-tree --name-only main   charts/tasktracker/templates/ | grep drill
echo "--- drill-quota.yaml in v1.2.0:"; git ls-tree --name-only v1.2.0 charts/tasktracker/templates/ | grep drill || echo "(not present)"
```

```text
Sat Nov 28 15:17:53 +06 2026
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       OutOfSync     Healthy
tasktracker-staging   Synced        Healthy
Error from server (NotFound): resourcequotas "drill-quota" not found
Sync Policy:        Manual
Sync Status:        Synced to v1.2.0 (9748c94)
Health Status:      Healthy
--- drill-quota.yaml on main:
charts/tasktracker/templates/drill-quota.yaml
--- drill-quota.yaml in v1.2.0:
(not present)
```

The quota was never created, and every existing dev resource kept running. Staging is unaffected for two reasons: it reads the tag `v1.2.0`, which points at a commit that does not contain `drill-quota.yaml`, so for staging nothing changed; and staging has manual sync, so even a change in its revision would not be applied until someone syncs it.

![Drill 4 staging unaffected](screenshots/task8-19-drill4-staging-unaffected.png)

The sync operation itself reported the same message and kept retrying:

```bash
argocd app get tasktracker-dev -o json | jq -r '.status.operationState | "\(.phase): \(.message)"'
```

```text
Running: one or more synchronization tasks are not valid: resource :ResourceQuota is not permitted in project dso202. Retrying attempt #4 at 9:18AM.
```

(9:18AM is UTC, 15:18 local time.)

![Drill 4 sync error](screenshots/task8-20-drill4-sync-error.png)

The Application watch shows `tasktracker-dev` going from Synced to OutOfSync and staying Healthy, while every other Application stays Synced:

![Drill 4 watch](screenshots/task8-21-drill4-watch.png)

**Restore** by reverting the commit on `main`:

```bash
git revert --no-edit 8ef2a3e
git push -q
git log --oneline -3
argocd app get tasktracker-dev --refresh > /dev/null
sleep 20
date
argocd app get tasktracker-dev | sed -n '12,14p'
kubectl get applications -n argocd
```

```text
[main 4e1fdb3] Revert "Adding drill quota"
 Date: Sat Nov 28 15:19:27 2026 +0600
 1 file changed, 15 deletions(-)
 delete mode 100644 charts/tasktracker/templates/drill-quota.yaml
4e1fdb3 (HEAD -> main, origin/main) Revert "Adding drill quota"
8ef2a3e Adding drill quota
fad9eb0 Removing prune drill
Sat Nov 28 15:19:52 +06 2026
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (4e1fdb3)
Health Status:      Healthy
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
```

![Drill 4 reverted](screenshots/task8-22-drill4-reverted.png)

Dev was Synced again as soon as Argo CD read the revert, because the live state already matched Git (the quota had never been created). The old sync operation for `8ef2a3e` was still in its retry backoff at that moment, and later ended as failed:

```bash
date
argocd app get tasktracker-dev -o json | jq -r '.status.operationState | "\(.phase) (\(.syncResult.revision // .operation.sync.revision)): \(.message)"'
argocd app get tasktracker-dev | sed -n '12,14p'
```

```text
Sat Nov 28 16:39:46 +06 2026
Failed (8ef2a3e5146b411af33d8d0cf9eb6d83a717fb88): one or more synchronization tasks are not valid: resource :ResourceQuota is not permitted in project dso202 (retried 5 times).
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (4e1fdb3)
Health Status:      Healthy
```

![Drill 4 final](screenshots/task8-24-drill4-final.png)

**Result.** My prediction held: the whole dev sync was refused with the message above, nothing was applied, staging stayed on `v1.2.0`, and the revert brought dev back to Synced, because the `dso202` AppProject only allows the kinds in its `namespaceResourceWhitelist` (Listing 8), and Argo CD checks every rendered resource against the project before it applies any of them.

### 8.5 Summary

| Drill | Change | Setting tested | What happened | Prediction held |
| --- | --- | --- | --- | --- |
| 1 | `kubectl scale` dev backend to 3 | `selfHeal: true` | reverted to 1 after about 17 s | yes |
| 2 | `kubectl scale` staging backend to 3 | manual sync | stayed at 3, OutOfSync, diff, fixed by manual sync | yes |
| 3 | add then `git rm` a ConfigMap | `prune: true` | created, then deleted from the cluster | yes |
| 4 | ResourceQuota in the chart | AppProject whitelist | sync refused, dev untouched, staging unaffected, revert restored | yes |

---

## Task 9: Rebuild from Git

The goal of this task is to destroy the cluster and rebuild it from this repository plus one backed up key. The database contents are expected to be lost, because application data is not in Git.

### 9.1 Before the rebuild (step 1)

I took a fresh backup of the sealing key with the same command as Task 4 step 2, overwriting the earlier file, and recorded the commit and the Applications:

```bash
date
kubectl get secret -n sealed-secrets -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml > ../dso202-keys/sealing-key.backup.yaml
chmod 600 ../dso202-keys/sealing-key.backup.yaml
ls -l ../dso202-keys/sealing-key.backup.yaml
kubectl get secret -n sealed-secrets -l sealedsecrets.bitnami.com/sealed-secrets-key
git rev-parse HEAD
git status -s
kubectl get applications -n argocd
argocd app get tasktracker-staging | sed -n '7,8p;12,14p'
```

```text
Sat Nov 28 16:44:56 +06 2026
-rw------- 1 tenzin tenzin 7087 Nov 28 16:44 ../dso202-keys/sealing-key.backup.yaml
NAME                      TYPE                DATA   AGE
sealed-secrets-key9wn7n   kubernetes.io/tls   2      12h
d48d9d00b36636a8b419a98c5d183780305df880
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           v1.2.0
Sync Policy:        Manual
Sync Status:        Synced to v1.2.0 (9748c94)
Health Status:      Healthy
```

The key backup is outside the repository (`../dso202-keys/`) and is never committed or shown. Only the file name, size and the key name are printed here.

![Before the rebuild](screenshots/task9-01-before-rebuild.png)

### 9.2 Delete and create the cluster (step 2)

```bash
date
kind delete cluster --name dso202-gitops
kind create cluster --name dso202-gitops --config cluster/kind-cluster.yaml
date
kubectl get nodes
kubectl get ns sealed-secrets argocd 2>&1
```

```text
Sat Nov 28 16:45:50 +06 2026
Deleting cluster "dso202-gitops" ...
Deleted nodes: ["dso202-gitops-control-plane" "dso202-gitops-worker" "dso202-gitops-worker2"]
Creating cluster "dso202-gitops" ...
 ✓ Ensuring node image (kindest/node:v1.36.1) 🖼 
 ✓ Preparing nodes 📦 📦 📦  
 ✓ Writing configuration 📜 
 ✓ Starting control-plane 🕹️ 
 ✓ Installing CNI 🔌 
 ✓ Installing StorageClass 💾 
 ✓ Joining worker nodes 🚜 
Set kubectl context to "kind-dso202-gitops"
You can now use your cluster with:

kubectl cluster-info --context kind-dso202-gitops

Have a question, bug, or feature request? Let us know! https://kind.sigs.k8s.io/#community 🙂
Sat Nov 28 16:46:38 +06 2026
NAME            STATUS     ROLES           AGE   VERSION
control-plane   NotReady   control-plane   12s   v1.36.1
worker-node-1   NotReady   <none>          1s    v1.36.1
worker-node-2   NotReady   <none>          1s    v1.36.1
Error from server (NotFound): namespaces "sealed-secrets" not found
Error from server (NotFound): namespaces "argocd" not found
```

**Start time: 16:45:50.** The new cluster is completely empty (no `argocd`, no `sealed-secrets`). The nodes were `NotReady` only for the first seconds, while the network plugin started.

![Delete and create](screenshots/task9-02-delete-create.png)

### 9.3 Restore the sealing key before the controller exists (step 3)

```bash
date
kubectl get nodes
kubectl create namespace sealed-secrets
kubectl apply -f ../dso202-keys/sealing-key.backup.yaml
kubectl get secret -n sealed-secrets -l sealedsecrets.bitnami.com/sealed-secrets-key
```

```text
Sat Nov 28 16:47:24 +06 2026
NAME            STATUS   ROLES           AGE   VERSION
control-plane   Ready    control-plane   58s   v1.36.1
worker-node-1   Ready    <none>          47s   v1.36.1
worker-node-2   Ready    <none>          47s   v1.36.1
namespace/sealed-secrets created
secret/sealed-secrets-key9wn7n created
NAME                      TYPE                DATA   AGE
sealed-secrets-key9wn7n   kubernetes.io/tls   2      1s
```

The backup applied without any `resourceVersion` or `uid` error, and the key has the same name as before the rebuild.

![Key restored](screenshots/task9-03-key-restored.png)

**Loading the images.** My Task Tracker images are my own amd64 builds and only exist in my local Docker (the images on Docker Hub are arm64 only, see Task 1 and Task 7). A new cluster starts with no images, so before the bootstrap I loaded them into the new nodes with `kind load`, in the same way as in Task 1. This only copies images onto the nodes; it does not apply anything to Kubernetes.

```bash
for img in dso202-frontend:1.0 dso202-frontend:1.1 dso202-backend:1.0 dso202-backend:1.1 dso202-db:1.0; do
  kind load docker-image sarojsanyasi/$img --name dso202-gitops
done
docker exec dso202-gitops-worker crictl images | grep dso202
date
```

```text
docker.io/sarojsanyasi/dso202-backend           1.0                  a79c445588905       58.6MB
docker.io/sarojsanyasi/dso202-backend           1.1                  96b3d67d780f6       62.2MB
docker.io/sarojsanyasi/dso202-db                1.0                  f1946bf28a518       117MB
docker.io/sarojsanyasi/dso202-frontend          1.0                  c3941f0f16274       28.8MB
docker.io/sarojsanyasi/dso202-frontend          1.1                  b66e32fd8c949       28.8MB
Sat Nov 28 16:48:49 +06 2026
```

(The `kind load` lines before this, one per image and node, are cut here.)

![Images loaded](screenshots/task9-04-images-loaded.png)

### 9.4 Bootstrap again (step 4)

I ran the two bootstrap steps exactly as in Task 2 and Task 3, and nothing else by hand:

```bash
kubectl apply -k bootstrap/argocd --server-side --force-conflicts
kubectl wait --for=condition=Available deployment --all -n argocd --timeout=300s
kubectl rollout status statefulset/argocd-application-controller -n argocd --timeout=300s
```

The terminal output of this step scrolled away before I captured it, so this is the state of the installation I checked afterwards (at 17:10, so the components are 21 minutes old, created at about 16:49; the screenshot was taken a few minutes later and shows 34m):

```bash
kubectl get deploy,statefulset -n argocd
argocd version --short
```

```text
NAME                                               READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/argocd-applicationset-controller   1/1     1            1           21m
deployment.apps/argocd-dex-server                  1/1     1            1           21m
deployment.apps/argocd-notifications-controller    1/1     1            1           21m
deployment.apps/argocd-redis                       1/1     1            1           21m
deployment.apps/argocd-repo-server                 1/1     1            1           21m
deployment.apps/argocd-server                      1/1     1            1           21m

NAME                                             READY   AGE
statefulset.apps/argocd-application-controller   1/1     21m
argocd: v3.5.6+c2b1e30
argocd-server: v3.5.6
```

![Bootstrap](screenshots/task9-05-bootstrap.png)

Then the root, with the watch of step 5 already running in a second terminal:

```bash
date
kubectl apply -f bootstrap/root
```

```text
Sat Nov 28 16:54:24 +06 2026
appproject.argoproj.io/platform created
Warning: metadata.finalizers: "resources-finalizer.argocd.argoproj.io": prefer a domain-qualified finalizer name including a path (/) to avoid accidental conflicts with other finalizer writers
application.argoproj.io/root created
```

![Root applied](screenshots/task9-06-root-applied.png)

### 9.5 Wave order (step 5)

I added a timestamp to every line of the watch:

```bash
kubectl get applications -n argocd -w | while read l; do echo "$(date +%T)  $l"; done
```

**A network problem first.** For the first 5.5 minutes the root stayed `Unknown`. The repo server could not download the repository from GitHub in time:

```text
ComparisonError: Failed to load target state: failed to generate manifest for source 1 of 1: rpc error: code = DeadlineExceeded desc = context deadline exceeded
```

```text
{"execID":"252e3","level":"error","msg":"`git fetch origin --tags --force --prune` failed timeout after 1m30s","time":"2026-11-28T10:57:22Z"}
```

A `git clone` of the same repository on my laptop also hung, so the cause was my internet connection at that moment, not the cluster. I switched to another connection (the laptop clone then took 9.7 seconds) and asked Argo CD to read Git again with `kubectl annotate application root -n argocd argocd.argoproj.io/refresh=hard --overwrite`, which only triggers a refresh and changes no workload. From then on everything ran by itself.

![Wave order, part 1](screenshots/task9-07-wave-order-1.png)

![Wave order, part 2](screenshots/task9-08-wave-order-2.png)

The order from the watch:

| Time | Event |
| --- | --- |
| 16:54:24 | root applied |
| 16:55:24 to 17:00:00 | root `Unknown` (Git fetch timing out, see above) |
| 17:00:00 | root reads Git, `OutOfSync` |
| 17:00:03 | `sealed-secrets` appears (wave -2) |
| 17:00:08 | `sealed-secrets` Synced; `platform-dev` and `platform-staging` appear (wave -1) |
| 17:00:20 | `platform-dev`, `platform-staging` and `sealed-secrets` Synced and **Healthy**; `tasktracker-dev` and `tasktracker-staging` appear (wave 0) |
| 17:00:21 | `tasktracker-staging` OutOfSync / Missing (manual, waits for me) |
| 17:00:56 | `tasktracker-dev` Synced and **Healthy**, root Healthy |

The `dso202` AppProject (wave -3) is not an Application, so it does not show in this watch; it was created by the root at the start (see 9.6). The platform Applications only became Healthy because the controller could decrypt the SealedSecrets with the restored key, which proves the restore. Once Argo CD could read Git, it took **56 seconds** from the root to a Healthy dev. As in Task 5, the root showed Healthy while staging was still unsynchronised, instead of `Progressing` as the brief expects.

### 9.6 Sign in again and synchronise staging (step 6)

First a check of dev and the projects:

```bash
date
curl -s -o /dev/null -w "dev frontend http://localhost:30080 -> HTTP %{http_code}\n" http://localhost:30080/
kubectl get appproject -n argocd
kubectl get applications -n argocd
```

```text
Sat Nov 28 17:02:08 +06 2026
dev frontend http://localhost:30080 -> HTTP 200
NAME       AGE
default    10m
dso202     2m7s
platform   7m44s
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   OutOfSync     Missing
```

![Dev working](screenshots/task9-09-dev-working.png)

I started the Argo CD port forward again (`kubectl port-forward svc/argocd-server -n argocd 8080:443`) and logged in with the new initial admin password. I passed the output of `argocd admin initial-password` straight into the login, so the password is never printed:

```bash
argocd login localhost:8080 --username admin --password "$(argocd admin initial-password -n argocd | head -1)" --insecure
argocd app sync tasktracker-staging > /dev/null
argocd app get tasktracker-staging | sed -n '7,8p;12,14p'
kubectl get applications -n argocd
date
```

```text
'admin:login' logged in successfully
Context 'localhost:8080' updated
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           v1.2.0
Sync Policy:        Manual
Sync Status:        Synced to v1.2.0 (9748c94)
Health Status:      Healthy
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
Sat Nov 28 17:03:30 +06 2026
```

Staging is on `v1.2.0 (9748c94)`, the same tag and commit as before the rebuild.

![Login and staging synced](screenshots/task9-10-login-staging-synced.png)

### 9.7 Verify both environments (step 7)

```bash
date
kubectl get pods -n dso202-dev
kubectl get pods -n dso202-staging
for ns in dso202-dev dso202-staging; do
  echo "== $ns: $(kubectl get deploy frontend-deployment backend-deployment -n $ns -o jsonpath='{range .items[*]}{.spec.template.spec.containers[0].image}  {end}')"
  echo "   smoke test: $(kubectl get job tasktracker-smoke-test -n $ns -o jsonpath='{.status.succeeded}') succeeded"
  kubectl logs job/tasktracker-smoke-test -n $ns | cut -c1-100
done
```

```text
Sat Nov 28 17:04:51 +06 2026
NAME                                   READY   STATUS      RESTARTS   AGE
backend-deployment-76f59bf7cd-sb42f    1/1     Running     0          4m12s
db-deployment-5779fcdd45-5j2nh         1/1     Running     0          4m29s
frontend-deployment-7cff866bcf-bgb52   1/1     Running     0          4m1s
tasktracker-smoke-test-ldb8f           0/1     Completed   0          3m55s
NAME                                   READY   STATUS      RESTARTS   AGE
backend-deployment-6bc678cb86-dhwhk    1/1     Running     0          111s
db-deployment-7f5d89fc45-qlf9s         1/1     Running     0          2m6s
frontend-deployment-78d878bc79-wf5w5   1/1     Running     0          104s
tasktracker-smoke-test-th8bz           0/1     Completed   0          97s
== dso202-dev: sarojsanyasi/dso202-frontend:1.1  sarojsanyasi/dso202-backend:1.1  
   smoke test: 1 succeeded
[{"id":1,"title":"Set up kind cluster","description":"Bring up the local cluster from Practical 1","
== dso202-staging: sarojsanyasi/dso202-frontend:1.1  sarojsanyasi/dso202-backend:1.1  
   smoke test: 1 succeeded
[{"id":1,"title":"Set up kind cluster","description":"Bring up the local cluster from Practical 1","
```

Both environments run the same releases as before the rebuild, and both smoke tests passed.

![Both environments verified](screenshots/task9-11-both-envs-verified.png)

**One task in each environment.** The browser frontend reaches the backend on port 8080, which was in use by the Argo CD port forward, so I created the tasks through the API with a port forward to each backend on a free port:

```bash
date
kubectl port-forward svc/backend-svc -n dso202-dev     18080:8080 > /dev/null 2>&1 &
kubectl port-forward svc/backend-svc -n dso202-staging 18081:8080 > /dev/null 2>&1 &
sleep 3
curl -s -X POST localhost:18080/api/tasks -H 'Content-Type: application/json' -d '{"title":"Rebuilt dev from Git","description":"Task 9: created after the cluster rebuild"}'; echo
curl -s -X POST localhost:18081/api/tasks -H 'Content-Type: application/json' -d '{"title":"Rebuilt staging from Git","description":"Task 9: created after the cluster rebuild"}'; echo
echo "== dev tasks:";     curl -s localhost:18080/api/tasks | grep -o '"title":"[^"]*"'
echo "== staging tasks:"; curl -s localhost:18081/api/tasks | grep -o '"title":"[^"]*"'
kill %1 %2
```

```text
Sat Nov 28 17:05:33 +06 2026
[1] 49014
[2] 49015
{"id":4,"title":"Rebuilt dev from Git","description":"Task 9: created after the cluster rebuild","status":"pending","created_at":"2026-11-28T11:05:36.145Z"}
{"id":4,"title":"Rebuilt staging from Git","description":"Task 9: created after the cluster rebuild","status":"pending","created_at":"2026-11-28T11:05:36.204Z"}
== dev tasks:
"title":"Set up kind cluster"
"title":"Write namespace manifest"
"title":"Wire ConfigMap and Secret"
"title":"Rebuilt dev from Git"
== staging tasks:
"title":"Set up kind cluster"
"title":"Write namespace manifest"
"title":"Wire ConfigMap and Secret"
"title":"Rebuilt staging from Git"
```

Each database only has the three starter rows from the database image plus its own new task. Everything else that was in the databases before the rebuild is gone, as the brief expects, and the two environments have separate databases.

![Tasks created](screenshots/task9-12-tasks-created.png)

Then I checked both frontends in the browser. For a moment I gave port 8080 to the backend instead of Argo CD (`kubectl port-forward svc/backend-svc -n dso202-dev 8080:8080`), and opened the dev frontend at `http://localhost:30080`:

![Dev frontend after the rebuild](screenshots/task9-13-dev-frontend.png)

For staging I forwarded the staging backend to 8080 and the staging frontend to 8081 (`kubectl port-forward svc/frontend-svc -n dso202-staging 8081:8080`), and opened `http://localhost:8081`:

![Staging frontend after the rebuild](screenshots/task9-14-staging-frontend.png)

Both pages show release 1.1, "BACKEND + DB ONLINE", and the task I created in that environment. Afterwards I started the Argo CD port forward again.

### 9.8 Fresh key backup and end state (step 8)

```bash
date
kubectl get secret -n sealed-secrets -l sealedsecrets.bitnami.com/sealed-secrets-key
kubectl get pods -n sealed-secrets
kubectl get secret -n sealed-secrets -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml > ../dso202-keys/sealing-key.backup.yaml
chmod 600 ../dso202-keys/sealing-key.backup.yaml
ls -l ../dso202-keys/sealing-key.backup.yaml
kubectl get applications -n argocd
git rev-parse HEAD
date
```

```text
Sat Nov 28 17:09:42 +06 2026
NAME                      TYPE                DATA   AGE
sealed-secrets-key9wn7n   kubernetes.io/tls   2      22m
NAME                                        READY   STATUS    RESTARTS   AGE
sealed-secrets-controller-8b5ffdf69-7m8tr   1/1     Running   0          9m35s
-rw------- 1 tenzin tenzin 14199 Nov 28 17:09 ../dso202-keys/sealing-key.backup.yaml
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
d48d9d00b36636a8b419a98c5d183780305df880
Sat Nov 28 17:09:43 +06 2026
```

**End time: 17:09:43.** There is still only one key, `sealed-secrets-key9wn7n`, created by my restore 22 minutes earlier; the controller started about 12 minutes after it and used it instead of generating its own. The backup is larger than before (14199 bytes instead of 7087) because `kubectl apply` added a `last-applied-configuration` annotation to the restored Secret, which repeats its content; it is still the same single key. `HEAD` is the same commit as before the rebuild, and every Application is Synced and Healthy.

![Final backup and end state](screenshots/task9-15-final-backup.png)

### 9.9 Elapsed time

| Step | Time |
| --- | --- |
| Start (`kind delete`, then `kind create`) | 16:45:50 |
| Cluster created | 16:46:38 |
| Key restored | 16:47:24 |
| Images loaded | 16:48:49 |
| Root applied | 16:54:24 |
| Root could read Git (network problem solved) | 17:00:00 |
| `tasktracker-dev` Healthy | 17:00:56 |
| Dev frontend checked, HTTP 200 | 17:02:08 |
| Staging synchronised | 17:03:30 |
| Fresh key backup, end | 17:09:43 |

**Total time from `kind create cluster` to a working dev frontend: about 16 minutes** (16:45:50 to 17:02:08). About 5.5 minutes of this were the stalled Git fetch on my slow connection (16:54:24 to 17:00:00); without it the rebuild would have taken about 11 minutes. Everything from Argo CD reading Git to a Healthy dev took less than one minute.

### 9.10 Q6

**(a) This assignment keeps the chart and the environment configuration in one repository. The Argo CD best practices guidance recommends separating configuration from application source code. State two advantages and two disadvantages of the single repository for this project.**

Advantages:

1. **A change to the chart and the values that go with it is one commit.** In Task 7 the fix forward needed the chart's `extraEnv` (contract C2) and the new `DB_POOL_SIZE` value to fit together. With one repository, one pull request and one tag (`v1.2.0`) hold both. So staging gets a chart and a configuration that were tested together in dev. The tag can never point at a chart that does not match its values.
2. **It is simple for a small project.** There is one repository, one set of Argo CD credentials, one history and one place to look. In Task 9 I only needed this repository and the key to rebuild everything. A reviewer can also read the whole system in one place.

Disadvantages:

1. **Every commit touches the deployment pipeline.** Argo CD watches the same repository for every Application. So even a commit that only changes `docs/` causes a refresh and can start a sync of dev. In Task 8 Drill 1, the self heal also synced my evidence commit `ae80af8`, which only changed `docs/`, and the PostSync smoke test ran again. With a separate configuration repository, documentation and chart work would not touch the deployed environments.
2. **Access cannot be separated.** Anyone who can merge a chart change can also change the staging pin or the environment values, and the other way round. In a real team, the developers who own the chart and the operators who approve promotions usually need different permissions. That is much easier with two repositories. The tags also mix both. A promotion that only changes configuration still needs a new tag, and that tag includes the whole chart.

**(b) After the rebuild, list everything that is not under GitOps control and, in one sentence each, how a production team usually handles it.**

- **The bootstrap layer** (the Argo CD installation in `bootstrap/argocd`, with its `argocd-cm` and `argocd-rbac-cm` patches): the files are in Git, but I applied them by hand with `kubectl apply -k`. If they drift, nothing corrects them. A production team usually installs Argo CD with infrastructure as code (for example Terraform or a cluster provisioning pipeline), and then lets Argo CD manage its own installation as an Application.
- **The root Application and the `platform` AppProject** (`bootstrap/root`): I also applied these by hand. If someone deleted the root, nothing would recreate it. Production teams create this one entry point in the same provisioning step as the cluster, so a new cluster comes up already pointing at the repository.
- **The sealing key**: it lives only in my backup file outside Git. If it is lost, every SealedSecret in the repository becomes useless. Production teams keep it in a secret manager or vault (for example HashiCorp Vault or a cloud secret manager) with restricted access and a rotation plan, or avoid the problem by using an external secrets operator that reads secrets from that store.
- **The database contents**: they were lost in the rebuild, because they are not in Git and not backed up. Production teams use a managed database service or scheduled backups (for example `pg_dump` or volume snapshots) with regularly tested restores.
- **Accounts and passwords inside Argo CD**: the new installation has a new initial admin password. The reviewer password from Task 6 is gone, because local account passwords are stored in `argocd-secret`, not in Git. Production teams use single sign on (OIDC through Dex or an identity provider) so that access comes from groups, not local passwords.
- **The cluster itself and the images on it**: I created the cluster by hand from `cluster/kind-cluster.yaml`, and I copied my images onto the nodes with `kind load`. In production the cluster is created by infrastructure as code, and the images are pushed to a registry that every node can pull from.

---

## Task 10 (Bonus): Chart and Values from Separate Sources

### 10.1 The changed Application

I converted `tasktracker-dev` into a two source Application. The first source renders the chart; the second source has no `path` and only exists so it can be referenced as `$values`. Because `$values` resolves to the root of the referenced source, the values file path is now relative to the repository root (`$values/environments/dev/values.yaml`) instead of relative to the chart directory (`../../environments/dev/values.yaml`). `source` and `sources` cannot appear together, so the old `source` block was replaced, not extended.

```bash
git --no-pager diff argocd/applications/tasktracker-dev.yaml
grep -c '^  source:' argocd/applications/tasktracker-dev.yaml
```

```text
diff --git a/argocd/applications/tasktracker-dev.yaml b/argocd/applications/tasktracker-dev.yaml
index 943f7ae..7b0e923 100644
--- a/argocd/applications/tasktracker-dev.yaml
+++ b/argocd/applications/tasktracker-dev.yaml
@@ -22,19 +22,23 @@ metadata:
 spec:
   project: dso202
 
-  source:
-    repoURL: https://github.com/Eyemusican/dso202-gitops.git
-    # Dev tracks a moving reference: every merge to main is deployed.
-    targetRevision: main
-    path: charts/tasktracker
-    helm:
-      # Fixed release name, so that object names are identical in every
-      # environment; the namespace is what distinguishes them.
-      releaseName: tasktracker
-      # Paths are relative to the chart directory (charts/tasktracker), so two
-      # levels up reaches the repository root.
-      valueFiles:
-        - ../../environments/dev/values.yaml
+  # Task 10: two sources. The first renders the chart; the second has no path
+  # and only exists to be referenced as $values, so the values file path is
+  # now relative to the repository root instead of the chart directory.
+  sources:
+    - repoURL: https://github.com/Eyemusican/dso202-gitops.git
+      # Dev tracks a moving reference: every merge to main is deployed.
+      targetRevision: main
+      path: charts/tasktracker
+      helm:
+        # Fixed release name, so that object names are identical in every
+        # environment; the namespace is what distinguishes them.
+        releaseName: tasktracker
+        valueFiles:
+          - $values/environments/dev/values.yaml
+    - repoURL: https://github.com/Eyemusican/dso202-gitops.git
+      targetRevision: main
+      ref: values
 
   destination:
     server: https://kubernetes.default.svc
0
```

![Task 10 diff](screenshots/task10-01-diff.png)

The complete file after the change:

```yaml
# =============================================================================
# File        : argocd/applications/tasktracker-dev.yaml
# Assignment  : DSO202 Assignment 4
# Descriptor  : Unit IV 4.3.1 (Application CRDs), 4.3.2 (sync policies),
#               4.3.3 (health checks); Unit III 3.2 (Helm)
# Purpose     : Deploys the Task Tracker Helm chart to the dev environment.
#               Dev follows the tip of main and heals itself automatically.
# =============================================================================
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: tasktracker-dev
  namespace: argocd
  labels:
    dso202/environment: dev
  annotations:
    # Wave 0: after the platform layer (wave -1) is Healthy, which includes the
    # namespace existing and the sealed credentials having been decrypted.
    argocd.argoproj.io/sync-wave: "0"
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: dso202

  # Task 10: two sources. The first renders the chart; the second has no path
  # and only exists to be referenced as $values, so the values file path is
  # now relative to the repository root instead of the chart directory.
  sources:
    - repoURL: https://github.com/Eyemusican/dso202-gitops.git
      # Dev tracks a moving reference: every merge to main is deployed.
      targetRevision: main
      path: charts/tasktracker
      helm:
        # Fixed release name, so that object names are identical in every
        # environment; the namespace is what distinguishes them.
        releaseName: tasktracker
        valueFiles:
          - $values/environments/dev/values.yaml
    - repoURL: https://github.com/Eyemusican/dso202-gitops.git
      targetRevision: main
      ref: values

  destination:
    server: https://kubernetes.default.svc
    namespace: dso202-dev

  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    retry:
      limit: 5
      backoff:
        duration: 10s
        factor: 2
        maxDuration: 3m
```

### 10.2 Result

I committed the change to `main`. The root Application manages this file, so it updated `tasktracker-dev` by itself:

```bash
git log --oneline -2
git commit -q -am "Updating dev app"
git push -q
git log --oneline -1
argocd app get root --refresh > /dev/null
sleep 15
date
argocd app get tasktracker-dev
kubectl get applications -n argocd
kubectl get pods -n dso202-dev
```

```text
726583a (HEAD -> main, origin/main) Updating task 9 evidence
a56a2df Adding task 9 evidence
a8e5d80 (HEAD -> main, origin/main) Updating dev app
Sat Nov 28 17:29:45 +06 2026
Name:               argocd/tasktracker-dev
Project:            dso202
Server:             https://kubernetes.default.svc
Namespace:          dso202-dev
URL:                https://localhost:8080/applications/tasktracker-dev
Sources:
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Path:             charts/tasktracker
  Helm Values:      $values/environments/dev/values.yaml
- Repo:             https://github.com/Eyemusican/dso202-gitops.git
  Target:           main
  Ref:              values
SyncWindow:         Sync Allowed
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main
Health Status:      Healthy

GROUP  KIND                   NAMESPACE   NAME                    STATUS     HEALTH   HOOK      MESSAGE
       ConfigMap              dso202-dev  task-tracker-config     Synced                        configmap/task-tracker-config created
       PersistentVolumeClaim  dso202-dev  db-pvc                  Synced     Healthy            persistentvolumeclaim/db-pvc created
       Service                dso202-dev  db-svc                  Synced     Healthy            service/db-svc created
apps   Deployment             dso202-dev  db-deployment           Synced     Healthy            deployment.apps/db-deployment created
       Service                dso202-dev  backend-svc             Synced     Healthy            service/backend-svc created
apps   Deployment             dso202-dev  backend-deployment      Synced     Healthy            deployment.apps/backend-deployment created
       Service                dso202-dev  frontend-svc            Synced     Healthy            service/frontend-svc created
apps   Deployment             dso202-dev  frontend-deployment     Synced     Healthy            deployment.apps/frontend-deployment created
batch  Job                    dso202-dev  tasktracker-smoke-test  Succeeded  Synced   PostSync  Reached expected number of succeeded pods
NAME                  SYNC STATUS   HEALTH STATUS
platform-dev          Synced        Healthy
platform-staging      Synced        Healthy
root                  Synced        Healthy
sealed-secrets        Synced        Healthy
tasktracker-dev       Synced        Healthy
tasktracker-staging   Synced        Healthy
NAME                                   READY   STATUS      RESTARTS   AGE
backend-deployment-76f59bf7cd-sb42f    1/1     Running     0          29m
db-deployment-5779fcdd45-5j2nh         1/1     Running     0          29m
frontend-deployment-7cff866bcf-bgb52   1/1     Running     0          28m
tasktracker-smoke-test-ldb8f           0/1     Completed   0          28m
```

`argocd app get` now lists two sources: the chart with `Helm Values: $values/environments/dev/values.yaml`, and the values source with `Ref: values` and no path. The Application is `Synced` and `Healthy`. The dev Pods kept their names and ages (28 to 29 minutes, from the Task 9 rebuild), and the smoke test is still the one from the rebuild. The two source version renders exactly the same manifests as before, so Argo CD had nothing to change in the cluster. (The `created` messages in the resource table are from the first sync after the rebuild.)

![Two sources](screenshots/task10-02-two-sources.png)

With two sources Argo CD records one revision per source, so the status line shows `Synced to main` without a commit. Both revisions are the current `main`:

```bash
argocd app get tasktracker-dev -o json | jq -r '.status.sync.revisions[]'
git rev-parse HEAD
```

```text
a8e5d803e1776f3b2298fba6ef96cb94fe9b61f8
a8e5d803e1776f3b2298fba6ef96cb94fe9b61f8
a8e5d803e1776f3b2298fba6ef96cb94fe9b61f8
```

Screenshot of the revisions output:

![Revisions](screenshots/task10-03-revisions.png)

### 10.3 When separating the sources is useful

In this repository both sources point at the same repository and the same `main`, so nothing changes in practice. Separating them becomes useful as soon as the chart and the configuration need to move at different speeds or belong to different people. For example, the chart could be published by the application team and pinned to a release tag, say `targetRevision: v1.2.0` on the first source, while the values come from a separate configuration repository on `main`. Then an operator can change the database pool size or the replica count for dev with a small commit in the configuration repository, without touching or retagging the chart, and a new chart version only reaches an environment when someone changes that one pin. This is also how teams deploy a public chart they do not own (for example from a Helm repository) with their own values file kept in their own Git repository, and it addresses the access problem I described in Q6 (a): the people who may change the chart and the people who may change an environment's settings can be given different repositories.
