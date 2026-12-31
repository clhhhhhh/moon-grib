# MoonGRIB

MoonGRIB 是用 MoonBit 编写的 GRIB2 库和命令行工具。它按变量、层次与时次查看文件内容，并从气象网格中提取指定区域，输出坐标、数值和缺测标记。

## 快速开始

需要 MoonBit 工具链。JavaScript 命令行入口需要 Node.js。字段编号、行号和列号从 0 开始。

可通过 `moon add clhhhhhh/moon-grib` 安装 [Mooncakes 包](https://mooncakes.io/docs/clhhhhhh/moon-grib)。

样例文件由库自带的编码器生成，不在仓库中随附：`forecast.grib2` 包含五种打包模板的五个字段，网格覆盖 100–102°E、39–40°N，中心格点缺测。

```sh
moon test --deny-warn
moon test --target js --deny-warn
moon build --target js
node _build/js/debug/build/examples/encode/encode.js > examples/forecast.grib2
moon run cmd/main --target js -- range-inventory examples/forecast.grib2
moon run cmd/main --target js -- range-window examples/forecast.grib2 0 100 39 102 40
moon run cmd/main --target js -- estimate examples/forecast.grib2 0 40 100 bilinear
moon run cmd/main --target js -- raster examples/forecast.grib2 0 100 39 102 40 asc
```

窗口参数依次为西、南、东、北，包含端点。西界大于东界表示跨日期变更线。经度输出范围为 `[-180, 180)`。窗口输出 CSV，`range-window` 另在标准错误流输出读取次数、字节数和解码数。栅格可导出 ASCII Grid 或 PGM，ASCII Grid 需要等间距的方形单元。

## JPEG 2000 与有限区域谱场

5.40 的 Node.js 示例使用 Python 3.11+、NumPy 及带 OpenJPEG 的 Pillow。请确保 `python` 在 PATH 中，运行 `python -m pip install numpy "Pillow>=11.3"`。用 `window` 查询，不支持按字节范围解压。仅调用其他模板无需安装此后端。

库调用方可传入 `open_archive(bytes, jpeg_decoder=openjpeg_decode)`，写入时将 `openjpeg_encode` 作为 `encode_jpeg2000` 的最后一个参数。两个内置适配器仅用于 Node.js CommonJS，每次调用一个 Python 子进程。其他目标可传入自己的编解码函数。解码函数接收裸 J2K，返回每个样本两字节的大端无符号整数。编码函数接收同样的样本、宽度和高度，返回无损 16 位裸 J2K。

5.53 用 `spectral FILE FIELD` 或 `Archive::decode_bifourier` 读取。每个波数对返回四个分量，沿 N 方向优先排列。`encode_bifourier` 接收完整的第 3 节、产品定义、子集设置和系数，复用输入的投影及子区域参数。此入口不执行空间反变换。

## 功能和格式范围

最终交付目标是完整符合 WMO-No. 306 FM 92 GRIB Edition 2。下表记录当前实现；模板覆盖、补齐顺序及验收证据见 [GRIB2 合规计划](GRIB2-CONFORMANCE.md)。

| 能力 | 入口或范围 |
| --- | --- |
| 文件和消息 | `open_archive` 从内存打开，`open_indexed` 按需读取。支持连续消息、消息内多字段、可选本地节和先前位图引用 |
| 地理窗口 | 规则经纬网格 3.0、规则高斯网格 3.40，支持正反方向、行列优先、交替扫描和缺测位图。规则经纬网可从无歧义的端点推算缺失步长 |
| 投影窗口 | `Archive::window`、`window` 和 `verify` 支持可变分辨率经纬网 3.4、按 WMO 第 37 版排列的旋转可变网格 3.5、矩形旋转经纬网 3.1、旋转高斯网 3.41、球面墨卡托 3.10、极射赤面 3.20、兰伯特正形圆锥 3.30、球面兰伯特方位等积 3.140。逐点反投影筛选，耗时随全图点数增长 |
| 缩减网格 | `Archive::window` 和 CLI `window` 支持逐行扫描（双向经纬轴及交替行）的全经度及区域缩减经纬网和高斯网（3.0、3.40），以及旋转后的 3.1、3.41。旋转网格需要逐点反变换后再筛选。按各行实际点数定位，行号包含空行。矩形插值、统计和范围读取仍限规则网格 |
| 扫描顺序 | `scan-values FILE FIELD` 在不依赖经纬度投影的情况下读取格点值和缺测位置。已对照旋转、极射赤面和缩减高斯等样例，输出索引从 0 开始 |
| 模板字段 | `scalars FILE FIELD SECTION` 输出第 3、4、5 节固定字段的起始字节、宽度和无符号原始值。位置从 1 开始。`set-scalar FILE FIELD SECTION OCTET RAW` 输出修改后的整条消息，调用方须确保语义和共享节一致 |
| 内存读取 | 简单打包 5.0、通用组拆分 5.2、一阶及二阶空间差分 5.3、单精度或双精度 IEEE 5.4、JPEG 2000 5.40、PNG 5.41、无符号 CCSDS 5.42，以及带代表值的游程打包 5.200 |
| 读取文件范围 | `range-window` 按需读取 5.0 和 5.4 的偏移区间，或对 5.200 从头分块扫描至最后一个请求的游程，`range-inventory` 仅读取消息结构和元数据 |
| 查询和比较 | `point`、`stats`、`estimate`、`profile`、`compare`。支持最近邻、双线性插值和缺测策略 |
| 时间轴 | 支持瞬时产品的有效时刻、点位和区域时间序列。`interval FILE all` 逐字段输出统计区间，已与 ecCodes 核对 79 个含统计区间的业务产品模板 |
| 谱系数 | `spectral FILE FIELD` 读取 3.50–3.53 搭配 5.50 或三角截断 5.51 的球谐系数。用 `encode_spectral_simple` 和 `encode_spectral_complex` 写出三角截断谱场 |
| 分组编码 | `encode_grouped` 用于规则经纬网格，`order=0` 写出 5.2，`order=1` 或 `order=2` 写出 5.3。缺测位置使用位图 |
| 导出和编码 | 窗口 CSV、JSON Lines、ASCII Grid、PGM。MoonBit API 可编码规则经纬网格的简单整数打包、IEEE32/64、JPEG 2000、PNG、无符号 CCSDS 或可选位宽的代表值游程 |

库入口 `open_indexed` 接受 `ByteSource` 回调，可以从本地文件或其他支持定位偏移的数据源读取。范围查询合并相邻字节段，位图存在时先构建缺测值索引。空间差分采用预处理与检查点恢复。PNG 在内存中解压整个数据段，最多接受 1000 万个已打包值。CLI 支持的具体命令可直接运行 `moon run cmd/main --target js` 查看。

## 验证与性能

运行 `verify FILE` 会解码每个字段的全部数值，逐字段输出 JSON 诊断。结构正确但数值无法读取的字段也会使命令以状态码 2 结束。库调用方用 `archive.validate(decode_values=true)` 做同样的检查。

对照实验需要 Python 3.11+ 和带 OpenJPEG 的 Pillow。

```sh
python -m pip install eccodes==2.50.1 numpy "Pillow>=11.3"
moon build --target js
python examples/verify_eccodes.py
python examples/verify_eccodes.py --same-field
python examples/verify_png.py
python examples/verify_ccsds.py
python examples/verify_spectral.py
python examples/verify_bifourier_jpeg.py
python examples/verify_encoded.py
python examples/verify_level_runs.py
python -B examples/benchmark_window.py
```

[既有逐点验证结果](examples/verification.json)覆盖四种数据表示和两种网格。同字段实验和 PNG 边界样本见[合规矩阵](GRIB2-CONFORMANCE.md)。 [窗口基准](examples/benchmark_results.json)使用一个由 16 条消息组成的 11,522,864 字节文件。每次对照检查三种命令的 CSV 输出完全一致，墙钟时间采用五次独立 CLI 启动的中位数。

| 窗口 | 格点数 | 整场解码后裁剪 | 内存内窗口解码 | 按范围读取 | 范围读取字节 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 小窗口 | 121 | 191.16 ms | 113.66 ms | 112.43 ms | 1152 |
| 大窗口 | 40401 | 238.30 ms | 182.57 ms | 202.60 ms | 81712 |

范围读取字节包含从文件读取的消息索引、字段元数据和负载，计时包含 Node.js 启动和 CSV 序列化。大窗口在本机上的范围读取耗时高于内存内窗口路径。

格式说明见 [ECMWF GRIB2 模板](https://codes.ecmwf.int/grib/) 与 [ecCodes 文档](https://sites.ecmwf.int/docs/eccodes/)。许可证为 Apache-2.0。

## 可复现的预报示例

```sh
moon build --target js
python -B examples/demo.py ./forecast-demo
python -B examples/verify_encoded.py
```

示例生成同一时次的五种 GRIB2 字段，列出字段清单，提取 3 × 2 的温度窗口并导出 PGM。示例对照简单打包、PNG 和 CCSDS 的窗口输出，检查缺测格点及图像尺寸。ecCodes 另行核对五条自编码消息的时间、坐标、数值和缺测状态。

### 读取 ecCodes 尾置旋转参数的 3.5 网格

当前源码的 `open_archive(bytes, eccodes_grid5=true)` 可用于旋转参数位于经纬度数组之后的 3.5 文件。命令行使用 `node _build/js/debug/build/cmd/main/main.js window-eccodes input.grib2 0 -180 -90 180 90`。标准 WMO 排列仍使用 `window`。两种布局长度相同，选错可能产生看似合理的错误坐标。该选项作用于整个归档中的 3.5 网格，其他模板不变。

### 选择输出精度

- 规则网格 5.4 用 `encode_ieee32` 写单精度，`encode_ieee` 仍写双精度。前者会舍入，转换后溢出的值返回错误，缺测值通过位图保留。
- 5.200 用 `encode_level_runs_bits` 的最后一个参数指定每个码字的位数。非空代表值应满足最大实际等级小于 2 的位宽次方减一。原 `encode_level_runs` 默认 8 位。读取索引最多容纳一千万段。
- 5.51 与 5.53 分别调用 `encode_spectral_complex` 和 `encode_bifourier`，可选参数 `double_subset=true` 仅提高未量化子集的精度，子集以外仍使用原来的量化位宽。

这些接口对应 GitHub 源码。构建 JS 后用 `python examples/verify_precision.py`、`python examples/verify_spectral.py`、`python examples/verify_bifourier_jpeg.py` 复核。对照依赖版本见 CI。

### 0.2.0 新增网格与使用边界

常规 window 接口增加 3.2、3.3、3.42、3.43 拉伸网格，3.12、3.13、3.23、3.31、3.33 球面投影以及 3.90、3.110、3.120、3.150。3.90 在 0.2.0 支持无旋转球面，地球外像元不输出。3.110 假设切点在中心。3.120 按扫描模式 0、米制距离、半径 6371229 米和扇区中心取样。HEALPix 支持中心点扫描 0，返回单行扫描索引。

3.100、3.101 使用 archive.located_window(index, section3, coordinates, bounds)。section3 为坐标来源的完整网格定义节，coordinates 是扫描顺序的 (纬度, 经度) 数组，调用方负责坐标来源。详见 [验证范围和复现命令](GRIB2-CONFORMANCE.md)。

### 0.2.1 新增能力

- 对按 120 字节记录存放的 GRIB 文件，CLI 自动识别消息结束后的零填充。库默认严格读取，按需调用 `open_archive(bytes, padded_records=true)` 或 `open_indexed(source, padded_records=true)`。只有补齐到下一个记录边界的全零字节才会被跳过。字段偏移仍指向原文件。
- 3.90 支持旋转和非赤道椭球卫星视图，采用 Y 轴扫描约定。支持 IAU 1965、GRS80、WGS84 和自定义长短轴。正角表示图像 +Y 向东偏，卫星在星下点大地法线上。验证范围见 GRIB2-CONFORMANCE.md。

- 模板 3.10、3.20、3.30 支持椭球墨卡托、极地立体和兰伯特正形圆锥反投影。3.13、3.23、3.33 共用相应的投影底层，附加参数仍受原有检查约束。
- 模板 4 的重复统计区间、参考期、验证期、邻域列表增加长度检查。主表版本 37 增加固定代码字段和重复统计区间的保留值检查。

### 以独立消息导出格点场（GitHub 源码）

`archive.repack_ieee(index)` 按扫描顺序解码一个场，重新写入 5.4、位图和数据节。默认使用双精度。传入 `single=true` 时转为单精度并拒绝溢出。用 `archive.write_scan_ieee(index, values)` 可以写入替换值，数组须采用原扫描顺序，缺测位置填 None。保留原标识、局地使用、网格和产品定义。单场最多一千万点，谱系数使用专用编码器。

构建 JS 后，`python examples/verify_matrix.py` 逐场核对转码前后数值、网格和产品定义。`python examples/verify_archive.py` 用 NAM 的多场消息检验独立导出。这验证了复用既有定义的格点写入，未涵盖所有模板的从零构造。
