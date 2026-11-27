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

````bash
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
````

````text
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
````

The `argocd` and `kubeseal` CLIs were not installed at first, so I installed them from their official release pages at the pinned versions (v3.5.6 and v0.40.0). Chart 2.20.0 with controller 0.40.0 is in the list, so nothing had to be reported to the tutor. Newer charts exist, but I stayed on the pinned version.

![Tool check](screenshots/task1-01-tool-check.png)

### 1.2 Checking the tutor's images (section 8)

````bash
for img in dso202-frontend:1.0 dso202-frontend:1.1 dso202-backend:1.0 dso202-backend:1.1 dso202-db:1.0; do
  echo "== sarojsanyasi/$img"
  docker manifest inspect sarojsanyasi/$img 2>&1 | grep -E '"architecture"|no such manifest|error' | sort -u
done
docker images | grep dso202
````

````text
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
````

The published `1.0` images are built for arm64 only, and my laptop is amd64, so they cannot run here. As in Assignments 1 to 3, I use my own amd64 builds of the same `1.0` images, made from the source the tutor gave us and loaded into the kind nodes. The `1.1` tags needed in Task 7 are not published under this account, so I will ask the tutor about them before Task 7.

![Tutor image check](screenshots/task1-02-image-check.png)

### 1.3 Repository layout and copied files (Task 1, steps 1 to 3)

I created the public repository `dso202-gitops` and committed `.gitignore` (Listing 1) as the very first commit, before any other file. Then I made the section 7 layout and copied in:

- the Assignment 3 Helm chart, to `charts/tasktracker/`
- the Assignment 2 ResourceQuota and LimitRange, to `platform/dev/quota-and-limits.yaml` and `platform/staging/quota-and-limits.yaml`, with the namespace changed to `dso202-dev` and `dso202-staging`
- the Practical 1 kind configuration, to `cluster/kind-cluster.yaml`, with the cluster name changed to `dso202-gitops`

In Assignment 2 I did not do the optional RBAC part, so there was no Role or RoleBinding to copy. That file is handled in Task 4.

````bash
git log --oneline --reverse
````

````text
942f409 Adding gitignore
b140427 Adding chart and cluster files
4504a81 Updating chart
6a961ed Updating chart templates
7993d8d Updating chart templates
6351245 Adding environment values
````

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

````bash
helm lint charts/tasktracker -f environments/dev/values.yaml
helm lint charts/tasktracker -f environments/staging/values.yaml
helm template tasktracker charts/tasktracker -f environments/dev/values.yaml | grep '^kind:' | sort | uniq -c
````

````text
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
````

Both environments lint with no errors (the icon line is only information). The chart renders four kinds: ConfigMap, Deployment, PersistentVolumeClaim and Service. This list is used again in Task 3.

![helm lint and kinds](screenshots/task1-04-helm-lint-kinds.png)

### 1.6 New kind cluster (Task 1, step 7)

#### Problem: port 30080 already in use

My first attempt failed with the failure mode the brief describes:

````bash
kind get clusters
kind delete cluster --name dso202
kind create cluster --name dso202-gitops --config cluster/kind-cluster.yaml
````

````text
No kind clusters found.
Deleting cluster "dso202" ...
Creating cluster "dso202-gitops" ...
 ✓ Ensuring node image (kindest/node:v1.36.1) 🖼
 ✗ Preparing nodes 📦 📦 📦
...
docker: Error response from daemon: ports are not available: exposing port TCP 127.0.0.1:30080 -> 127.0.0.1:0: listen tcp4 127.0.0.1:30080: bind: Only one usage of each socket address (protocol/network address/port) is normally permitted.
````

![Port 30080 error](screenshots/task1-05-port-30080-error.png)

`kind` said there were no clusters, but something still held port 30080. In Windows PowerShell I found the owner of the port:

````powershell
Get-NetTCPConnection -LocalPort 30080 | Select-Object LocalAddress, LocalPort, State, OwningProcess
Get-Process -Id (Get-NetTCPConnection -LocalPort 30080).OwningProcess | Select-Object Id, ProcessName, Path
````

````text
LocalAddress LocalPort  State OwningProcess
------------ ---------  ----- -------------
127.0.0.1        30080 Listen         17180

   Id ProcessName Path
   -- ----------- ----
17180 wslrelay    C:\Program Files\WSL\wslrelay.exe
````

![Port owner on Windows](screenshots/task1-06-port-owner-wslrelay.png)

`wslrelay` only forwards a port from inside WSL to Windows, so I looked inside Ubuntu:

````bash
sudo ss -ltnp | grep 30080
ps -o pid,cmd -C dockerd
````

````text
LISTEN 0      4096        127.0.0.1:30080      0.0.0.0:*    users:(("docker-proxy",pid=1016,fd=7))
  PID CMD
  319 /usr/bin/dockerd -H fd:// --containerd=/run/containerd/containerd.sock
````

![Port owner in WSL](screenshots/task1-07-port-owner-docker-proxy.png)

The cause was two Docker engines on one laptop. Earlier in the semester I had installed Docker inside Ubuntu, and the old `dso202` cluster ran on that engine. Later Docker Desktop took over `/var/run/docker.sock`, so my `docker` and `kind` commands talked to Docker Desktop, which had no clusters, while the old engine kept running the old cluster and kept port 30080. That is why `kind delete cluster --name dso202` found nothing to delete.

#### Fix

I stopped and disabled the old engine inside Ubuntu, so that only Docker Desktop is used from now on:

````bash
sudo systemctl disable --now docker.service docker.socket
sudo ss -ltnp | grep 30080 || echo "port 30080 is free"
docker info --format '{{.Name}} | {{.OperatingSystem}}'
````

````text
Removed "/etc/systemd/system/multi-user.target.wants/docker.service".
Removed "/etc/systemd/system/sockets.target.wants/docker.socket".
Disabling 'docker.service', but its triggering units are still active:
docker.socket
port 30080 is free
docker-desktop | Docker Desktop
````

![Port freed](screenshots/task1-08-port-freed.png)

#### Cluster created

````bash
kind get clusters
kind create cluster --name dso202-gitops --config cluster/kind-cluster.yaml
````

````text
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
````

![Cluster created](screenshots/task1-09-cluster-created.png)

````bash
kubectl wait --for=condition=Ready nodes --all --timeout=120s
kubectl config current-context
kubectl get nodes
docker ps --filter name=dso202-gitops --format '{{.Names}}   {{.Ports}}'
````

````text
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
````

The context is `kind-dso202-gitops`, all three nodes are `Ready`, and host port 30080 is mapped on the control plane node, as step 7 requires.

![Nodes ready and port mapping](screenshots/task1-10-nodes-ready.png)
