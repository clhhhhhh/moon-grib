# GRIB2 合规计划与复审案例

最终交付以 WMO-No. 306 FM 92 GRIB Edition 2 为准。本次整改使用 WMO 主表 v37 盘点覆盖，最终交付仍须覆盖选定主表的全部有效标准模板、代码表和组合约束。中心自定义的本地扩展应保留原始信息和标识，中心私有语义由扩展处理。参考 [WMO 手册](https://community.wmo.int/site/knowledge-hub/programmes-and-initiatives/wmo-information-system-wis/wis-publications/about-manual-on-codes-volume-i2) 和 [v37 发布记录](https://github.com/wmo-im/GRIB2/releases/tag/v37)。

| 层次 | 当前可验证范围 | 完整交付的剩余工作 |
| --- | --- | --- |
| 消息、节和位图 | 连续消息、消息内多字段、可选本地节、显式位图和先前位图引用 | 逐条核对节顺序、模板间约束、预定义位图、本地扩展保留与错误诊断 |
| 网格与产品定义 | 规则 3.0、3.40，另有 3.50、3.61–3.63 谱系数入口。支持常见瞬时字段和 4.8–4.12 的统计时间区间 | 按主表补齐投影、缩减及其他网格，以及产品模板、统计和代码表 |
| 数据表示与解码 | 5.0、5.2、5.3、5.4、5.40、5.41、5.42、5.50、5.51、5.53、5.200 | 各模板的位宽、网格组合和验证边界见下表 |
| 编码与互操作 | 规则经纬网格的 5.0、5.2、5.3、IEEE64 5.4、JPEG 2000 5.40、PNG 5.41、无符号 CCSDS 5.42 和 8 位 5.200，以及三角截断谱场 5.50、5.51 和有限区域谱场 5.53，可由 ecCodes 解码 | 补齐其余编码选项、跨实现双向读取及量化误差检查 |

验收按 WMO 主表建立逐模板矩阵，分别记录读取、编码、组合约束、测试向量和验证结果。每个有效模板须有可复现的正向样例与适用的边界或无效输入测试。使用 ecCodes 做双向交叉验证；对照工具缺少对应能力时，使用按规范构造并独立核验的向量。地理窗口查询建立在标准解码上，按字节范围读取是可单独验证的优化。

## 产品模板补充验证

运行 `moon build --target js` 和 `python examples/verify_products.py`。ecCodes 对 4.3、4.4、4.7、4.15、4.40–43、4.45–49、4.60–61 编码，MoonGRIB 核对预报单位、时效和缩放后的第一固定面。另为 4.42、4.43、4.46、4.47、4.61 接入统计区间解析。此处只统计公共字段读取，未验证这些模板的全部专有字段和反向编码。

## WMO v37 模板盘点

以下编号来自 v37 的代码表 3.1、4.0、5.0，省略保留值、本地保留值和缺测标记。4.143 的 `Operatinal` 是源表拼写，计入业务模板。

| 分类 | 业务模板 | 项目当前实现 |
| --- | --- | --- |
| [网格定义 3.1](https://github.com/wmo-im/GRIB2/blob/v37/GRIB2_CodeFlag_3_1_CodeTable_en.csv) | 32 个。0–5、10、12–13、20、23、30–31、33、40–43、50–53、61–63、90、100–101、110、120、140、150 | 规则 3.0 和 3.40 可读，规则 3.0 可写并能从无歧义的端点推算缺失步长。3.50、3.61–3.63 用独立的谱系数入口 |
| [产品定义 4.0](https://github.com/wmo-im/GRIB2/blob/v37/GRIB2_CodeFlag_4_0_CodeTable_en.csv) | 181 个。0–9、11–15、20、31–35、40–43、45–51、53–55、57–63、67–68、70–73、76–207、254 | 4.0–4.12、4.15、4.40–43、4.45–49、4.60–61 提取共用元数据。4.8–12、4.42–43、4.46–47、4.61 提取统计区间，新增五种通过闰日跨月测试。4.0 可写。特有字段、其他模板和组合待核验 |
| [数据表示 5.0](https://github.com/wmo-im/GRIB2/blob/v37/GRIB2_CodeFlag_5_0_CodeTable_en.csv) | 11 个。0、2–4、40–42、50–51、53、200 | 具体实现与证据见下表 |

实验性模板包括 3.1000、3.1100、3.1200，4.10、4.1000–1002、4.1100–1101，以及 5.1、5.61。4.30、4.44、4.56 在该版本已弃用。这些模板的兼容情况尚未验证。

## 数据表示模板与验证范围

| 模板 | 读取 | 写入 | 已运行的外部验证 |
| --- | --- | --- | --- |
| 5.0 简单打包 | 内存与范围 | 规则经纬网 | ecCodes 双向，含缺测位图 |
| 5.2 复杂打包 | 内存 | 通用组拆分，缺测用位图 | ecCodes 双向，含常量组和不足 64 点的尾组 |
| 5.3 空间差分 | 内存 | 一阶和二阶，缺测用位图 | ecCodes 同字段输入，反向分别验证两种阶数 |
| 5.4 IEEE | 内存与范围，32 或 64 位 | 规则经纬网，64 位 | ecCodes 双向，含缺测位图 |
| 5.40 JPEG 2000 | 外部码流后端，单分量无符号 1–16 位 | 无损 16 位，支持位图 | ecCodes 读取与写入对照，5 类损坏输入 |
| 5.41 PNG | 内存，最多 1000 万个打包值 | 规则经纬网 | ecCodes → MoonGRIB 逐点核对 1–31 位，MoonGRIB → ecCodes 核对 1–32 位。另有 32 位独立读取样本 |
| 5.42 CCSDS | 内存，规则网格无符号样本，最多 1000 万个打包值 | 规则经纬网，无符号定长或 Rice 子块 | ecCodes 双向，含位图。另核对四种块模式和三个异常输入 |
| 5.50 简单打包谱系数 | 3.50 中的表示类型 1、模式 1，保留原始系数顺序 | 三角截断 | ecCodes → MoonGRIB 逐项核对 4160 个系数。MoonGRIB → ecCodes 逐项核对 6 个系数 |
| 5.51 复杂打包球谐谱系数 | 3.50 三角截断，IEEE32 或 IEEE64 子集 | 三角截断，IEEE32 子集，支持拉普拉斯缩放 | ecCodes 输入 3 × 4160 个系数，反向验证 12 个系数，拒绝 4 类异常输入 |
| 5.53 复杂打包有限区域谱系数 | 3.61–3.63，IEEE32/64 子集 | 复用第 3 节，IEEE32 子集 | ecCodes 核对 6 组 IEEE32 和 1 组反向输出，IEEE64 用 6 组独立向量核对 |
| 5.200 代表值游程 | 内存 | 规则经纬网，8 位 | ecCodes 对照独立构造的读取样本及 MoonGRIB 生成的消息 |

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

另用 `python examples/verify_level_runs.py` 独立验证 5.200 解码。样本包含多位游程、十进制缩放和内部缺测，共 576 个格点。测试要求输出与 ecCodes 相同，并检查截断、非法首代码和多余码字。`python examples/verify_encoded.py` 则用 ecCodes 读取 MoonGRIB 写出的 8 位 5.200。5.200 的字节范围读取仍待实现。[ECMWF 模板 5.200](https://codes.ecmwf.int/grib/format/grib2/templates/5/200/)
