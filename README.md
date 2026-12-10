# Flash Learn

Flash Learn 是面向手机的碎片化外语学习应用。V0.0.1 提供日语词卡、分类和已学会列表。

## 本地运行

使用 Node.js 20.19+ 或 22.12+（推荐 LTS）及 pnpm。

```sh
pnpm install
pnpm dev
```

在电脑浏览器打开 [http://localhost:5173/](http://localhost:5173/)。

```sh
pnpm typecheck
pnpm build
```

## 项目结构

- `src/words.json` 保存带稳定 ID 的初始词库。
- `src/learning.ts` 实现独立于界面和存储的学习规则。
- `src/storage.ts` 使用 IndexedDB 保存已学会词汇 ID、当前分类和本轮队列。
- `src/main.tsx` 提供学习、分类和已学会页面。

记录保存在当前浏览器及访问源中。请用同一浏览器和地址打开应用以继续学习。

见 [需求说明](docs/REQUIREMENTS.md) 和 [更新记录](CHANGELOG.md)。
