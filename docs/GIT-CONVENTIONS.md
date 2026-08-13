# Git 与提交规范（GIT-CONVENTIONS）

> 定义分支策略、提交信息格式与 PR 流程，适用于 `asus-fanctl` 仓库。

## 1. 分支策略

| 分支 | 用途 |
|------|------|
| `master` / `main` | 生产环境代码（当前仓库主分支为 `master`） |
| `dev` | 集成分支 |
| `feature/*` | 新功能开发 |
| `fix/*` | 修复分支 |
| `hotfix/*` | 紧急生产修复 |

- 功能开发从 `dev` 切出 `feature/*`，完成后合回 `dev`。
- 发布从 `dev` 合入 `master` 并打 Tag。

## 2. 提交信息格式

```
<type>: <description>

[可选正文]

[可选页脚]
```

### 类型（type）
| 类型 | 描述 |
|------|------|
| feat | 新增功能 |
| fix | 修复 bug |
| docs | 文档更新 |
| style | 代码风格调整 |
| refactor | 代码重构 |
| test | 测试相关 |
| chore | 构建/依赖/配置变更 |
| perf | 性能优化 |
| ci | CI/CD 配置变更 |
| revert | 回滚提交 |

### 描述要求
- 简短明了，≤ 50 字符
- 首字母小写，以动词开头，无句号结尾
- 示例：`feat: 新增 AS6404T 实验性支持`

### 正文（可选）
- 每行 ≤ 72 字符
- 说明变更原因与影响

### 页脚（可选）
- 引用 issue/PR：`Closes #123`
- 标注 breaking changes

### 版本要求
- 提交信息须包含版本变更说明（正文或页脚标注新版本号）。
- 示例：`chore: 同步文档并升级版本至 v1.3.0`

## 3. 提交前检查

- [ ] 被改动文件头注释版本已同步（见 [VERSIONING.md](./VERSIONING.md)）
- [ ] `manifest` 与 `spec` 版本号已升级
- [ ] 无 `console.log` / `debugger` 残留
- [ ] Shell 通过 `shellcheck`，C 通过编译无 warning
- [ ] `CHANGELOG.md` 已更新

## 4. PR 流程

1. `git add` → `commit` → `push` 到功能分支。
2. 创建 PR 到 `dev`（发布时到 `master`）。
3. PR 标题格式同提交规范。
4. PR 描述包含：变更总结 + 动机 + 测试说明。

## 5. 安全与红线

- 不得提交密钥、Token、私钥。
- 不强制 squash 合并，保留提交历史便于回滚。
- 不执行破坏性 Git 操作（`push --force`、`reset --hard`）除非用户明确要求。

## 6. 标签

- 发布打 annotated tag：`git tag -a vX.Y.Z -m "vX.Y.Z: <摘要>"`。
- Tag 命名与 `manifest` 版本严格一致。
