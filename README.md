<!--
=============================================================================
File        : README.md
Assignment  : DSO202 Assignment 4
Purpose     : Purpose, pinned versions, bootstrap and cleanup commands,
              credentials note and the written answers Q1 to Q6.
=============================================================================
-->

# DSO202 Assignment 4: GitOps Delivery of the Task Tracker with Argo CD

**Student:** Tenzin Namgay (GitHub `Eyemusican`), BE Software Engineering, CST

## Purpose

This repository is the complete desired state of my Task Tracker platform (frontend, backend and PostgreSQL from Assignment 1, packaged as the Helm chart from Assignment 3). Argo CD reads it and keeps a local kind cluster equal to it:

- **dev** (`dso202-dev`) follows `main` with automated sync, prune and self heal.
- **staging** (`dso202-staging`) is pinned to a release tag and only changes through a reviewed commit and a manual sync.
- Credentials are only stored as SealedSecrets. The plaintext never enters Git.
- The whole system can be rebuilt from this repository plus one backed up key (proven in Task 9).

All command output is in [`docs/evidence.md`](docs/evidence.md), one section per task, and the screenshots are in `docs/screenshots/`.

## Repository layout

```text
dso202-gitops/
├── README.md                     this file
├── .gitignore                    keeps keys and plaintext Secrets out of Git (Listing 1)
├── cluster/kind-cluster.yaml     kind cluster (3 nodes, NodePort 30080 mapped to the host)
├── bootstrap/                    applied by hand, once per cluster
│   ├── argocd/                   Argo CD install, pinned (Listings 2 to 5)
│   └── root/                     platform AppProject and root Application (Listings 6, 7)
├── argocd/                       watched by the root Application
│   ├── projects/dso202.yaml      workload AppProject, sync wave -3 (Listing 8)
│   └── applications/             sealed-secrets (wave -2), platform-dev/staging (wave -1),
│                                 tasktracker-dev/staging (wave 0)
├── platform/{dev,staging}/       namespace, quota and limits, read only RBAC, SealedSecret
├── charts/tasktracker/           the Task Tracker Helm chart (contract C1 to C11, PostSync smoke test)
├── environments/{dev,staging}/   values per environment
└── docs/                         evidence.md and screenshots
```

## Pinned versions

Nothing in this repository uses `latest`, `stable`, `master` or `HEAD` as a version.

| Component | Version |
| --- | --- |
| kind | v0.32.0 (node image `kindest/node:v1.36.1`) |
| kubectl | v1.36.0 |
| Helm | v4.3.0 |
| Argo CD (install manifest and CLI) | v3.5.6 |
| Sealed Secrets Helm chart | 2.20.0 (controller 0.40.0) |
| kubeseal | v0.40.0 |
| Task Tracker chart | `tasktracker` 0.2.0 |
| Images in dev and staging | `sarojsanyasi/dso202-frontend:1.1`, `sarojsanyasi/dso202-backend:1.1`, `sarojsanyasi/dso202-db:1.0` |
| Release tags | `v1.0.0` (baseline), `v1.1.0` (frontend 1.1), `v1.2.0` (backend 1.1 with `DB_POOL_SIZE`) |

Staging currently runs `v1.2.0`; dev follows `main`.

**Images.** The images I use are my own amd64 builds with the same names and tags, loaded into kind with `kind load docker-image` (the published images are arm64 only, and the `1.1` release did not exist when I did Task 7). This is explained in `docs/evidence.md`, Task 1 and Task 7.

## Build from an empty machine

This needs Docker, kind, kubectl, Helm, the `argocd` CLI and `kubeseal` at the versions above, and the sealing key backup in `../dso202-keys/` (outside this repository).

```bash
git clone https://github.com/Eyemusican/dso202-gitops.git
cd dso202-gitops

# 1. Cluster
kind create cluster --name dso202-gitops --config cluster/kind-cluster.yaml

# 2. Restore the sealing key BEFORE the Sealed Secrets controller exists
kubectl create namespace sealed-secrets
kubectl apply -f ../dso202-keys/sealing-key.backup.yaml

# 3. Load the Task Tracker images into the nodes (my own amd64 builds)
for img in dso202-frontend:1.0 dso202-frontend:1.1 dso202-backend:1.0 dso202-backend:1.1 dso202-db:1.0; do
  kind load docker-image sarojsanyasi/$img --name dso202-gitops
done

# 4. Bootstrap Argo CD
kubectl apply -k bootstrap/argocd --server-side --force-conflicts
kubectl wait --for=condition=Available deployment --all -n argocd --timeout=300s
kubectl rollout status statefulset/argocd-application-controller -n argocd --timeout=300s

# 5. Root Application; everything else comes from Git in wave order
kubectl apply -f bootstrap/root
kubectl get applications -n argocd -w

# 6. Sign in (in a second terminal: kubectl port-forward svc/argocd-server -n argocd 8080:443)
argocd login localhost:8080 --username admin --password "$(argocd admin initial-password -n argocd | head -1)" --insecure

# 7. Staging is manual by design
argocd app sync tasktracker-staging
```

- Dev frontend: `http://localhost:30080`
- Staging frontend: `kubectl port-forward svc/frontend-svc -n dso202-staging 8081:8080`, then `http://localhost:8081`

If the key backup is lost, the controller generates a new key and every SealedSecret in `platform/*/` must be sealed again with `kubeseal` for its own namespace (see Q2).

After any rebuild, take a fresh key backup:

```bash
kubectl get secret -n sealed-secrets -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml > ../dso202-keys/sealing-key.backup.yaml
chmod 600 ../dso202-keys/sealing-key.backup.yaml
```

## Releasing and promoting

1. Change `environments/*/values.yaml` on a branch, open a pull request and squash merge it. Dev deploys it automatically.
2. When dev is healthy, tag the commit on `main` (for example `git tag -a v1.3.0`) and push the tag.
3. Change `targetRevision` in `argocd/applications/tasktracker-staging.yaml` to the new tag in a pull request, merge it, then run `argocd app sync tasktracker-staging`.
4. A bad release is undone with `git revert` in a pull request, never with `argocd app rollback` or a force push (see Q5).

## Cleanup

```bash
kind delete cluster --name dso202-gitops
```

This removes the cluster and the database contents. The repository and `../dso202-keys/` are kept.

## Credentials note

- No credential value is stored anywhere in this repository or its history. The database credentials are committed only as SealedSecrets (`platform/dev/` and `platform/staging/`), sealed with strict scope for their own name and namespace, with different users and passwords per environment.
- The plaintext input used for sealing was kept outside Git and deleted after sealing; `.gitignore` (Listing 1) also blocks key files and plaintext Secret files.
- The sealing key backup and the `reviewer` password are only in `../dso202-keys/` on my laptop, with permissions `600`. They are never committed, printed or shown in a screenshot.
- The Argo CD admin password is the generated initial password of each installation, read with `argocd admin initial-password`; it is never written to a file.
- History checks for credential values are in `docs/evidence.md`, Task 4.

## Deviations from the listings

Every deviation is explained where it happens in `docs/evidence.md`. In short:

- Chart contract changes from my Assignment 3 chart (chart renamed `tasktracker`, `existingSecret`, `extraEnv`, readiness probes, `progressDeadlineSeconds: 120`); the smoke test requests and limits were raised to 50m and 64Mi because the Assignment 2 LimitRange minimum rejects the Listing 13 values (Tasks 1 and 5).
- The `dso202` whitelist: added PersistentVolumeClaim, removed StatefulSet and ServiceAccount (Task 3), and later added ReplicaSet and Pod so Pods and logs are visible in Argo CD (Task 6).
- `platform/<env>/rbac.yaml` written new, because Assignment 2 had no RBAC files (Task 4).
- Own amd64 images, including my own `1.1` builds that follow the release notes in section 8 of the brief (Tasks 1 and 7).
- Task 10 (bonus) is done: `tasktracker-dev` is now a two source Application with the values referenced as `$values`.

## Written answers

The answers are also in `docs/evidence.md` next to the evidence of each task; section numbers such as "section 5.4" refer to that file.

### Q1

**Why is the `platform` project applied by hand while `dso202` is created by the root Application, and which risk arises if `dso202` is allowed to deploy into the `argocd` namespace?**

The root Application belongs to the `platform` project. Argo CD will not create an Application if its project does not exist yet. So `platform` must exist before the root, and the root cannot create its own project. That is why I apply `platform` by hand, once, during bootstrap. It is also the administrator level project: it allows every cluster scoped kind, and it is the only project that may target `argocd`. So it is safer if only a person can change it on purpose, and not any merge to `main`. The `dso202` project is just a normal boundary for the workloads. It is a file in `argocd/projects/`, the root creates it in wave `-3`, and every change to it goes through Git like everything else.

Application and AppProject objects live in the `argocd` namespace. So if `dso202` could deploy into `argocd`, the chart could include one of these objects. One commit to the chart could then create an Application in the `platform` project, or a new project that allows every kind and every namespace. The workload project would break out of its own limits and get administrator rights over the whole cluster. This is why the Argo CD documentation treats write access to the `argocd` namespace as administrator capability.

### Q2

**What does strict scope prevent, what is lost if the sealing key is lost, and what must be done?**

With strict scope, the name and the namespace are part of what is encrypted. So a SealedSecret can only become a Secret with exactly that name, in exactly that namespace. This stops someone from copying the sealed dev credentials into another namespace, or under another name, to get them decrypted in a place where they are allowed to read Secrets. It also stops one environment from using another environment's credentials by mistake. That is why I had to seal dev and staging separately.

If the sealing key is lost, nobody can ever read the SealedSecrets in the repository again, because only that private key can decrypt them. The Secrets that already exist in the running cluster keep working. But a new cluster cannot create them. After a rebuild, the platform Applications would go `Degraded` with `no key could decrypt secret`, and the workloads could not start without their credentials. To fix it, I would have to:

1. install the controller, so it makes a new key;
2. get the plaintext values again, or choose new ones and change the database password to match;
3. seal every Secret again for each namespace with the new key, and commit the new files;
4. take a backup of the new key straight away.

### Q3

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

### Q4

**What does Argo CD RBAC control, what does Kubernetes RBAC control, and where is each configured? What would change in `policy.csv` if SSO were connected?**

Argo CD RBAC controls what a person can do through Argo CD itself, in the UI, the CLI or the API. It decides which Applications and projects they can see, and whether they can sync, delete, read logs, open a terminal and so on. It is configured in the `argocd-rbac-cm` ConfigMap in the `argocd` namespace (`policy.csv` and `policy.default`). In my repository it lives in Git as `bootstrap/argocd/argocd-rbac-cm-patch.yaml`. Local users like `reviewer` are declared in `argocd-cm`.

Kubernetes RBAC controls what a user or ServiceAccount can do directly with the Kubernetes API, for example `kubectl get pods` in a namespace. It is configured with Role, RoleBinding, ClusterRole and ClusterRoleBinding objects. In my repository that is `platform/<env>/rbac.yaml`, delivered by the platform Applications. The two systems are separate. Argo CD acts on the cluster through its own ServiceAccounts, so a person with only Argo CD rights never needs Kubernetes rights. And someone with `kubectl` rights can go around Argo CD completely.

If the organisation's identity provider were connected through SSO, I would not need the local `reviewer` account any more. The rules in `policy.csv` would be written for the groups that the identity provider sends. For example: `g, dso202-reviewers, role:dso202-reviewer`, together with `p, role:dso202-reviewer, applications, get, dso202/*, allow` and the logs rule for that role. Then access is managed by adding people to the group, or removing them, in the identity provider. Nobody has to create and delete local accounts and passwords in Argo CD.

### Q5

**Why is `argocd app rollback` refused here, what is the equivalent operation in a GitOps workflow, and why is `git revert` preferred to deleting the bad commit from history?**

`argocd app rollback` deploys an older revision from the Application's history straight to the cluster. It does not change Git. With automated sync, that cannot last. Argo CD would see that the cluster no longer matches `main` and sync the bad commit straight back. So Argo CD refuses a rollback while auto sync is enabled. That is exactly the message I got: `rollback cannot be initiated when auto-sync is enabled`. The only way to roll back would be to switch off automated sync first. But then Git would no longer describe what is running.

The GitOps equivalent is to change the desired state in Git. I revert the bad commit on a branch, review it in a pull request, and merge it. Argo CD then pulls the reverted state, and the cluster goes back to the old version by itself, as in step 8. The rollback is a normal commit, so it is reviewed, recorded, and can itself be undone.

`git revert` is preferred to deleting the commit, because it adds a new commit instead of rewriting history. Deleting the bad commit would need a force push to `main`. That changes the history that everyone else and Argo CD already have. It can break other people's clones and branches, and it removes the record of what went wrong. With a revert, the history keeps both the bad change (`378dfca`) and its undo (`bb6ced2`). So anyone can see what was deployed, when, and how it was fixed. This is the "versioned and immutable" principle.

### Q6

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
