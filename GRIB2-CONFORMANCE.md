# GRIB2 合规计划与复审案例

最终交付以 WMO-No. 306 FM 92 GRIB Edition 2 为准。本次整改使用 WMO 主表 v37 盘点覆盖，最终交付仍须覆盖选定主表的全部有效标准模板、代码表和组合约束。中心自定义的本地扩展应保留原始信息和标识，中心私有语义由扩展处理。参考 [WMO 手册](https://community.wmo.int/site/knowledge-hub/programmes-and-initiatives/wmo-information-system-wis/wis-publications/about-manual-on-codes-volume-i2) 和 [v37 发布记录](https://github.com/wmo-im/GRIB2/releases/tag/v37)。

| 层次 | 当前可验证范围 | 完整交付的剩余工作 |
| --- | --- | --- |
| 消息、节和位图 | 连续消息、消息内多字段、可选本地节、显式位图和先前位图引用 | 逐条核对节顺序、模板间约束、预定义位图、本地扩展保留与错误诊断 |
| 网格与产品定义 | 地理窗口支持规则和全经度及区域缩减 3.0、3.40，另有 3.50–3.53、3.61–3.63 谱系数入口。扫描值读取独立于坐标投影。181 个产品模板已实测公共字段 | 其余投影、区域缩减网格、专有字段、次级统计区间和代码表 |
| 数据表示与解码 | 5.0、5.2、5.3、5.4、5.40、5.41、5.42、5.50、5.51、5.53、5.200 | 各模板的位宽、网格组合和验证边界见下表 |
| 编码与互操作 | 规则经纬网格的 5.0、5.2、5.3、IEEE32/64 5.4、JPEG 2000 5.40、PNG 5.41、无符号 CCSDS 5.42 和 8 位 5.200，以及三角截断谱场 5.50、5.51 和有限区域谱场 5.53，可由 ecCodes 解码 | 补齐其余编码选项、跨实现双向读取及量化误差检查 |

验收按 WMO 主表建立逐模板矩阵，分别记录读取、编码、组合约束、测试向量和验证结果。每个有效模板须有可复现的正向样例与适用的边界或无效输入测试。使用 ecCodes 做双向交叉验证；对照工具缺少对应能力时，使用按规范构造并独立核验的向量。地理窗口查询建立在标准解码上，按字节范围读取是可单独验证的优化。

## 产品模板补充验证

### 投影窗口

构建 JS 后用 `python -m pip install pyproj==3.7.2 eccodes==2.50.1 numpy` 和 `python examples/verify_projected.py` 复现。3.1、3.4、3.5、3.41、3.10、3.20、3.30、3.140 共 13 个带缺测位图的样例，核对整图 14,144 个位置及跨日期变更线窗口。3.20、3.30 和球面 3.140 分别覆盖南北半球，3.140 用 PROJ 核验，3.30 另测相切圆锥。3.4 和 3.5 测试非法末纬度，其余样例测试零列数。

3.4 和 3.5 使用 ecCodes 生成消息和缺测位图，按 WMO 第 37 版写入非等距坐标，3.5 用 PROJ 独立核对反旋转。实测本机 ecCodes 写出的 3.5 南极参数位于向量之后，与标准第 49–60 字节位置不同。默认按标准位置读取。另用 ecCodes 直接设置 longitude、latitude 数组生成尾置参数消息，使用 window-eccodes 核对全部 496 点、跨日期线窗口及非法末纬度。两种布局长度相同，需根据生产端选择，测试仅覆盖该样本。

旋转高斯网用 ecCodes 读取原始高斯轴，由 PROJ 独立反旋转。其余样例直接对照 ecCodes。经纬度误差各小于 0.00002 度，行列、缺测与数值要求一致。PROJ 仅用于验证。

上述投影限显式矩形、非交错网格。墨卡托要求方向角为零，极射赤面和兰伯特不接受双极形式，兰伯特不含额外旋转。三种平面投影按球体计算。窗口按逻辑行列顺序逐点反投影，不对这些网格开放规则经纬轴的插值接口。

### 产品元数据

用 `moon build --target js` 构建命令行和示例。安装 `eccodes==2.50.1` 和 NumPy 后在仓库根目录复现。

| 命令 | 样本和核对项 |
| --- | --- |
| `python examples/verify_products.py` | ecCodes 生成全部 181 种业务产品模板。内存和索引的清单逐行一致。核对 167 个预报时效、163 对固定面、79 个跨闰日统计区间，其他字段检查不存在。MoonBit 将参数编号从 0 改成 1，逐字节确认只有该位置变化，再由 ecCodes 读回编号并检查值数量 |
| `python examples/verify_layouts.py` | 32 种网格、11 种数据表示的节头，核对 657 个固定字段的宽度、边界、原始值和不重叠性。每个节头选最后一个字段原值回写，43 条消息全部保持逐字节一致。样本仅用于节头布局检验 |
| `python examples/verify_scan.py` | 6 份网格样例分别使用简单打包和 IEEE，12 组扫描序列共 43,816 个位置逐点核对，包含缺测值。按扫描序号返回数据，不生成推测的地理坐标 |
| `python examples/verify_reduced.py` | ecCodes 的 reduced_gg_pl_32 和 reduced_ll 两份样例。核对跨日期变更线、零度经线和高纬窗口中的 496 和 20,082 个位置。逐项检查行列、经纬度、位图缺测和数值。另检查损坏的行长、未知列表解释和不支持的扫描方式 |

旋转缩减网格 3.1、3.41 在 ecCodes 生成的原网格上按规范插入旋转参数，用 PROJ 独立计算期望坐标，分别核对 21,913 和 442 个窗口位置。这些 PROJ 对照使用全经度模式 0。区域 PL 的独立测试见下文。

缩减网格窗口按 PL 列表累加取得每行的物理偏移，再按该行点数计算经度间距。支持微度单位、扫描模式 0、全经度或区域、按行记录点数的 3.0 和 3.40。高斯纬度按勒让德多项式的根定位。缩减网格可用 `Archive::window`、`window` 和 `verify`，不支持假设每行等宽的矩形 API。

[模板布局表](template-layouts.csv)按节号与模板号列出固定位置，0 表示没有静态偏移。4.53–54、57–58、67–68、113–116 等按数量字段计算偏移，4.34、91、206 的时间区间位置也取决于重复记录数。索引读取仅在定位到更远的固定面时扩展前缀。4.105 等的附加参考期、验证期保留原始字节，仅解析主统计区间。

用 [WMO v37 源表](https://codeload.github.com/wmo-im/GRIB2/zip/refs/tags/v37)执行 `python examples/generate_layouts.py v37.zip` 后运行 `moon fmt`。脚本核对归档摘要并保留 [MIT 许可](WMO-LICENSE.md)。4.146 第二固定面值按 ecCodes 实际使用的 31–34 字节处理，4.149 第一固定面缩放因子按第 24 字节处理。原始字段写入只保证边界与位宽，不会重算长度、校验业务含义或自动调整其他节。多字段消息的共享节会同时影响多个字段。

## WMO v37 模板盘点

以下编号来自 v37 的代码表 3.1、4.0、5.0，省略保留值、本地保留值和缺测标记。4.143 的 `Operatinal` 是源表拼写，计入业务模板。

| 分类 | 业务模板 | 项目当前实现 |
| --- | --- | --- |
| [网格定义 3.1](https://github.com/wmo-im/GRIB2/blob/v37/GRIB2_CodeFlag_3_1_CodeTable_en.csv) | 32 个。0–5、10、12–13、20、23、30–31、33、40–43、50–53、61–63、90、100–101、110、120、140、150 | 完整行和缩减行 3.0、3.1、3.40、3.41 均有地理窗口案例，另测 3.4、3.5、3.10、3.20、3.30、3.140，规则 3.0 可写并能从无歧义的端点推算缺失步长。3.50–3.53、3.61–3.63 用独立的谱系数入口 |
| [产品定义 4.0](https://github.com/wmo-im/GRIB2/blob/v37/GRIB2_CodeFlag_4_0_CodeTable_en.csv) | 181 个。0–9、11–15、20、31–35、40–43、45–51、53–55、57–63、67–68、70–73、76–207、254 | 全部实测公共元数据、参数编号回写，4.0 可从头生成。其余模板的专有语义和从头编码仍需逐项验证 |
| [数据表示 5.0](https://github.com/wmo-im/GRIB2/blob/v37/GRIB2_CodeFlag_5_0_CodeTable_en.csv) | 11 个。0、2–4、40–42、50–51、53、200 | 具体实现与证据见下表 |

实验性模板包括 3.1000、3.1100、3.1200，4.10、4.1000–1002、4.1100–1101，以及 5.1、5.61。4.30、4.44、4.56 在该版本已弃用。这些模板的兼容情况尚未验证。

## 数据表示模板与验证范围

| 模板 | 读取 | 写入 | 已运行的外部验证 |
| --- | --- | --- | --- |
| 5.0 简单打包 | 内存与范围 | 规则经纬网 | ecCodes 双向，含缺测位图 |
| 5.2 复杂打包 | 内存 | 通用组拆分，缺测用位图 | ecCodes 双向，含常量组和不足 64 点的尾组 |
| 5.3 空间差分 | 内存 | 一阶和二阶，缺测用位图 | ecCodes 同字段输入，反向分别验证两种阶数 |
| 5.4 IEEE | 内存与范围，32 或 64 位 | 规则经纬网，32 或 64 位 | ecCodes 双向，含缺测位图 |
| 5.40 JPEG 2000 | 外部码流后端，单分量无符号 1–16 位 | 无损 16 位，支持位图 | ecCodes 读取与写入对照，5 类损坏输入 |
| 5.41 PNG | 内存，最多 1000 万个打包值 | 规则经纬网 | ecCodes → MoonGRIB 逐点核对 1–31 位，MoonGRIB → ecCodes 核对 1–32 位。另有 32 位独立读取样本 |
| 5.42 CCSDS | 内存，规则网格无符号样本，最多 1000 万个打包值 | 规则经纬网，无符号定长或 Rice 子块 | ecCodes 双向，含位图。另核对四种块模式和三个异常输入 |
| 5.50 简单打包谱系数 | 3.50–3.53 中的表示类型 1、模式 1，保留原始系数顺序 | 三角截断 | ecCodes → MoonGRIB 逐项核对 4160 个系数。MoonGRIB → ecCodes 逐项核对 6 个系数 |
| 5.51 复杂打包球谐谱系数 | 3.50–3.53 三角截断，IEEE32 或 IEEE64 子集 | 三角截断，IEEE32/64 子集，支持拉普拉斯缩放 | ecCodes 输入 3 × 4160 个系数，反向验证 12 个系数，拒绝 4 类异常输入 |
| 5.53 复杂打包有限区域谱系数 | 3.61–3.63，IEEE32/64 子集 | 复用第 3 节，IEEE32/64 子集 | ecCodes 核对 6 组 IEEE32 和 1 组反向输出，IEEE64 用 6 组独立向量核对 |
| 5.200 代表值游程 | 内存、分块范围读取 | 规则经纬网，2–32 位非空向量 | 8 位由 ecCodes 对照独立构造的读取样本及 MoonGRIB 生成的消息 |

网格、产品、数据表示三者的组合仍需逐项核验。表中的互操作案例只支持对所列样本及入口的结论。

用 `python examples/verify_encoded.py` 核对 5.2 和 5.3 的三条 146 点消息。编码要求有效点数大于差分阶数且不超过 2000 万，组基准和残差最多 32 位，最小差分使用 4 字节符号量值。参考 [模板 5.3](https://www.nco.ncep.noaa.gov/pmb/docs/grib2/grib2_doc/grib2_temp5-3.shtml)。

用 `python examples/verify_spectral.py` 对照 [模板 5.51](https://www.nco.ncep.noaa.gov/pmb/docs/grib2/grib2_doc/grib2_temp5-51.shtml) 的三组 ecCodes 解码结果。相对和绝对容差均为 1e-11。写入时子集以外的系数按给定位宽量化，反向测试使用可精确表示的样本。此入口返回谱系数，不做空间反变换。

[5.40](https://www.nco.ncep.noaa.gov/pmb/docs/grib2/grib2_doc/grib2_temp5-40.shtml) 的报文结构、单分量检查、位图和缩放由 MoonBit 处理，码流依赖外部编解码器。只测无损样本。单场上限 1000 万个打包值。

[5.53](https://www.nco.ncep.noaa.gov/pmb/docs/grib2/grib2_doc/grib2_temp5-53.shtml) 采用矩形、椭圆和菱形截断，每种测试两种轴模式。独立构造第 5、7 节并与 ecCodes 对照。IEEE64 子集在本机 ecCodes 2.50.1 触发断言，故单独与解析公式对照。单场上限 1000 万个系数。未验证全部非对称截断与投影语义。

## 同一字段的七种打包

ecCodes 将同一份合成的 2 米气温字段（参数 167，单位 K）分别编码为简单打包（5.0）、复杂打包（5.2）、空间差分（5.3）、IEEE 浮点（5.4）、JPEG 2000（5.40）、PNG（5.41）和 CCSDS（5.42）。七个文件使用相同的 24 × 24 规则经纬网格、源数值和缺测位图。

```sh
python -m pip install eccodes==2.50.1 "Pillow>=11.3" numpy
moon build --target js
python -B examples/verify_eccodes.py --same-field
python -B examples/verify_png.py
python -B examples/verify_ccsds.py
python -B examples/verify_spectral.py
python -B examples/verify_bifourier_jpeg.py
python -B examples/verify_encoded.py
```

七种输入各检查 576 个格点，其中 83 个缺测。脚本核对实际打包模板、逐点对照 ecCodes 的坐标与数值、检查缺测位置，并要求七份 MoonGRIB 窗口 CSV 逐字节相同。5.0 和 5.4 另要求范围读取与内存读取一致。另用 ecCodes 对照 4.8–4.12 的统计描述及跨日时刻。这些测试已纳入 GitHub Actions。

CCSDS 解码覆盖定长、Rice、第二扩展及零块模式。标准参数和打包格式参见 [GRIB2 5.42](https://www.nco.ncep.noaa.gov/pmb/docs/grib2/grib2_doc/grib2_temp5-42.shtml) 和 [CCSDS 121.0-B-3](https://ccsds.org/wp-content/uploads/gravity_forms/5-448e85c647331d9cbaf66c096458bdd5/2025/01/121x0b3.pdf?gv-iframe=true)。

5.41 的有效位数与 PNG 像素存储宽度分别处理。例如，ecCodes 写出的 12 位码字存储在 16 位灰度像素中。读入时检查超出有效位数的高位，写出时按整字节选择像素布局。每种外部输入对照 576 个格点及缺测位置。

PNG 独立样本覆盖 1、2、4、8、16、24、32 位、普通扫描和 Adam7、常数场、五种行滤波，以及错误尺寸、CRC、解压长度等八种无效输入。编码反向检查由 ecCodes 完成。参见 [WMO 模板 7.41](https://www.nco.ncep.noaa.gov/pmb/docs/grib2/grib2_doc/grib2_temp7-41.shtml) 和 [PNG 标准](https://www.w3.org/TR/png-3/)。

另用 `python examples/verify_level_runs.py` 独立验证 5.200 解码。样本包含多位游程、十进制缩放和内部缺测，共 576 个格点。测试要求输出与 ecCodes 相同，并检查截断、非法首代码和多余码字。`python examples/verify_encoded.py` 则用 ecCodes 读取 MoonGRIB 写出的 8 位 5.200。5.200 的 range-window 在规则网格上从载荷起点分块扫描，读至覆盖最后一个目标序号的游程，必要时预读下一个码字。提前结束不检查未读后缀，完整校验请用 verify。[ECMWF 模板 5.200](https://codes.ecmwf.int/grib/format/grib2/templates/5/200/)

### 数据表示模板补测

`examples/verify_precision.py` 按 Python struct 的大端单精度位模式核对 5.4，包含非精确小数、次正规数和缺测。5.200 针对 2–32 位逐位构造参考序列，核对第 7 节和地理窗口。只有 8 位游程另经 ecCodes 读取，不将其余位宽计入 ecCodes 互操作。独立替换消息维度和载荷形成 1001 × 1000 交替等级，核对最后两点。索引仍设一千万段资源上限。

5.51 的单、双精度输入由 ecCodes 生成。反向输出的单精度由 ecCodes 读取。双精度小样本在本机 ecCodes 触发断言，改用独立 IEEE64 字节向量核对 6 个未量化系数，并核对全部 12 个解码值。5.53 的双精度子集用独立构造的二进制前缀核对，并与原始 48 项系数比较。Windows ecCodes 2.50.1 仍可能中止。Linux LP64 CI 对 5.51、5.53 另做双精度反读和 5.53 重打包。

## 产品模板与格点打包交叉验证

在 CI 的 JS 示例构建和 ecCodes 环境中运行 `python examples/verify_matrix.py`。
脚本用 ecCodes 构造 181 种第 4 节，分别替换 MoonGRIB 示例消息的产品定义并重算消息长度。
网格固定为 3.0，打包模板为 5.0、5.2、5.3（一阶和二阶）、5.4、5.40、5.41、5.42、5.200。
MoonGRIB 读取串接消息并导出整窗，逐场核对模板编号、点数、行列、缺测位置和 ecCodes 解码值，数值容差为零。

本地通过 1,629 个组合，共 85,794 个格点。该实验验证产品段布局变化对格点读取的影响。
合成组合不能证明每种产品在气象业务上的适用性，也不覆盖其他网格、谱系数或全部产品专有字段的语义。

## 集合预报与跨网格验证

`Archive::ensemble_product(index)` 读取成员类型、扰动编号和集合大小，或派生预报类型和集合大小。
255 转为 None，零值和本地代码保持原值。未覆盖的布局返回 None，不将多字节成员编号解释为单字节。
`python examples/verify_ensemble.py` 列出并验证 78 种布局，含重复波段和可变分布参数。
白盒测试另检查截断、垂直坐标尾部和统计区间数量。

`python examples/verify_grid_matrix.py` 以 ecCodes 对 3.1、3.4、3.5、3.10、3.20、3.30、3.41、3.140
各自的同一带位图字段分别做 5.0、5.4、5.41、5.42 打包。核对整窗行列和缺测值，再修改参数编号，
逐字节确认其余内容不变，交回 ecCodes 复读。32 组共 46,656 个点。
这是元数据编辑往返，未重新编码第 7 节。3.5 使用标准顺序。坐标另由 verify_projected.py 对照。

## 区域 PL、集合编号和谱网格

按 [表 3.11](https://codes.ecmwf.int/grib/format/grib2/ctables/3/11/) 区分两种 PL。解释 1 从整圈网格中选取落在闭区间内的经度节点，按实际节点数计算位图偏移。解释 2 按每行点数在两端点间等分。仅支持微度和扫描 0。白盒用例覆盖跨零度及跨 180°。
LargeMember 保存四字节编号和总数，缺测值为全 1。没有单个成员编号的布局返回空编号。聚合校验检查范围计数。
3.51–3.53 沿用 3.50 的系数顺序，保留旋转和拉伸参数。verify_spectral.py 对每种网格核对 5.50 和三种 5.51 输入，每场 4160 项，另检查非法极点。未做球谐逆变换。

## 代码表

运行 `python examples/generate_codes.py _build/v37.zip` 再执行 `moon fmt`。源归档与布局生成器共用 SHA-256，许可见 WMO-LICENSE.md。
code_status、flag_status 和 Variable::code_status 查询 4878 条带数字的记录，含区间、缺测、本地使用、停用和试验标记。
4.243 的开放本地段按 32768–65534 索引。4.225 读取 BUFR 020003，4.230、4.233 读取 C-14。未知项返回 None。
查询结果供调用方判断，不能据此推断任意模板组合有效。代码查询不展开业务注释，主表版本为 37 时 validate 会检查保留代码及谱打包与网格的对应关系。


## 0.2.0 复测

代码生成目录还需 [CCT.zip](https://codeload.github.com/wmo-im/CCT/zip/86b4a855bd3ad779d2a64a2a6a9189351eebf89b) 和 [BUFR4.zip](https://codeload.github.com/wmo-im/BUFR4/zip/6a993796bf2661deb9cfe4da25435d5870566b20)。脚本按 SHA-256 校验两个 CSV。各自许可证随仓库提供。

- python examples/verify_extra_grids.py 对照 3.2、3.3、3.42、3.43 拉伸，3.12 球面横轴墨卡托，3.13、3.23、3.33 基础投影，3.31 球面 Albers，3.90 正射，3.110 中心切点，3.120 径向，以及 3.150 两种排序。样例仅检查列出的参数组合。扩展域未单独裁切。3.90 有限高度的后续实测见下文。
- 3.100 和 3.101 的 located_window 接收完整第 3 节和按扫描顺序排列的坐标，核对字节及点数。mesh_wbtest.mbt 检查跨经线、位图和错误绑定。未从三角剖分推导顶点，未联网查询 UUID。
- python examples/verify_archive.py 按固定提交获取 [cfgrib 样本](https://github.com/ecmwf/cfgrib/tree/6614be6f651c4dd6fd22c7d80decdc2208a19ce0/tests/sample-data)，校验散列并跳过消息间零填充。7 文件、89 场、268001 点。比对扫描模式 0 的整窗、缺测和数值，未涵盖全部数据中心、坐标和打包方式。

## 卫星视图和原始档案追加回归

`python examples/verify_satellite.py` 按 [地球形状表](https://codes.ecmwf.int/grib/format/grib2/ctables/3/2/) 和 [3.90](https://codes.ecmwf.int/grib/format/grib2/templates/3/90/) 构造 6 个有限高度样本，用 PROJ geos 独立核对可见区域、坐标、位图缺测和跨日期变更线窗口。地球形状编号 2、3、4、5、6、7，各 198 个可见像元。异常样本覆盖无效高度、原点缺测、零间距与旋转图像。椭球限赤道视点，未验证其他扫描轴。

`python examples/verify_archive.py` 对 9 份原始档案比较 inventory 和 range-inventory。前 7 份核对 89 场、268001 点，另两份分别核对交替扫描的 49761 点和海浪预报的三个窗口。海浪场总计 4512981 点，其中 4052 点按 PROJ 的独立经纬度索引与 ecCodes 逐值核对。总计 321814 个点值，不把未查询部分计入覆盖。测试脚本只在生成预期字段时拆分消息。CLI 直接读取带填充的原始档案。
