import '../models/industry_template.dart';

/// Built-in cross-industry templates covering all requested domains + General.
/// Users can also clone or author custom templates at runtime.
class BuiltInTemplates {
  const BuiltInTemplates._();

  static const List<IndustryTemplate> all = [
    // 1. 工程设计
    IndustryTemplate(
      id: 'engineering',
      name: '工程设计',
      category: '工程与科研',
      shortCode: 'ENG',
      description: '适用于建筑、机械、电气、市政与工业工程设计图纸、计算书与变更归档管理。',
      iconKey: 'architecture',
      accentColorValue: 0xFF3B82F6,
      defaultFolders: [
        '01_立项与勘察',
        '02_方案与初设',
        '03_施工图与CAD',
        '04_计算书与规范',
        '05_变更与会审',
        '06_竣工与交付',
      ],
      fields: [
        IndustryFieldDef(key: 'client', label: '建设单位/甲方', hint: '单位名称'),
        IndustryFieldDef(key: 'location', label: '工程地点', hint: '省市/场址'),
        IndustryFieldDef(
          key: 'stage',
          label: '设计阶段',
          defaultValue: '方案设计',
          options: ['前期勘察', '方案设计', '初步设计', '施工图设计', '竣工图'],
        ),
        IndustryFieldDef(
          key: 'reviewStatus',
          label: '图审状态',
          defaultValue: '待送审',
          options: ['待送审', '审查中', '整改回复', '审查通过'],
        ),
        IndustryFieldDef(key: 'lead', label: '专业负责人', hint: '总工/主设人'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '勘察资料汇总与设计输入确认', offsetDays: 7),
        MilestoneTemplate(title: '方案设计与内部评审', offsetDays: 21),
        MilestoneTemplate(title: '初步设计与概算定稿', offsetDays: 42),
        MilestoneTemplate(title: '施工图出图与多专业校审', offsetDays: 70),
        MilestoneTemplate(title: '图纸会审与设计变更闭合', offsetDays: 90),
        MilestoneTemplate(title: '竣工图整理与归档移交', offsetDays: 120),
      ],
      archiveChecklist: [
        '所有最终版施工图（DWG/PDF）已加盖图章并放至交付目录',
        '结构/机电等计算书与规范依据完整齐全',
        '全部设计变更单、联系单及会审纪要已编号留存',
        '竣工图与现场实施一致并完成验收签认',
      ],
    ),

    // 2. 科研项目
    IndustryTemplate(
      id: 'research',
      name: '科研项目',
      category: '工程与科研',
      shortCode: 'RES',
      description: '适用于课题申报、文献调研、实验数据、算法模型、论文专利及结题验收全周期管理。',
      iconKey: 'science',
      accentColorValue: 0xFF6366F1,
      defaultFolders: [
        '01_立项与申报书',
        '02_文献与调研',
        '03_实验方案与原始数据',
        '04_代码与模型',
        '05_论文与专利成果',
        '06_经费与结题验收',
      ],
      fields: [
        IndustryFieldDef(key: 'grantNo', label: '课题/基金编号', hint: '如 NSFC-2026-XXX'),
        IndustryFieldDef(key: 'funding', label: '资助来源', hint: '国家级/省部级/横向'),
        IndustryFieldDef(key: 'pi', label: '课题负责人(PI)', hint: '姓名'),
        IndustryFieldDef(
          key: 'confidentiality',
          label: '保密/数据等级',
          defaultValue: '内部',
          options: ['公开', '内部', '受控', '机密'],
        ),
        IndustryFieldDef(key: 'expectedOutput', label: '预期成果', hint: '论文/专利/样机'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '文献综述与开题论证', offsetDays: 14),
        MilestoneTemplate(title: '实验方案定型与环境搭建', offsetDays: 35),
        MilestoneTemplate(title: '核心数据采集与分析验证', offsetDays: 75),
        MilestoneTemplate(title: '中期检查与阶段汇报', offsetDays: 110),
        MilestoneTemplate(title: '论文撰写/专利申请提交', offsetDays: 150),
        MilestoneTemplate(title: '结题报告与成果归档', offsetDays: 180),
      ],
      archiveChecklist: [
        '任务书/立项申报书及伦理/审批文件已归档',
        '原始实验数据、处理脚本与可复现说明文档齐全',
        '已发表论文终稿、录用通知或专利受理书已收集',
        '经费决算表与结题验收意见已签字留存',
      ],
    ),

    // 3. 财务管理
    IndustryTemplate(
      id: 'finance',
      name: '财务管理',
      category: '政企与合规',
      shortCode: 'FIN',
      description: '适用于年度决算、专项审计、税务筹划、预算编制与凭证报表统一归集。',
      iconKey: 'account_balance',
      accentColorValue: 0xFF10B981,
      defaultFolders: [
        '01_预算与计划',
        '02_原始凭证与发票',
        '03_账簿与财务报表',
        '04_税务申报与回执',
        '05_审计与内控资料',
        '06_决算与封账归档',
      ],
      fields: [
        IndustryFieldDef(key: 'period', label: '会计期间', hint: '如 2026 Q4 / 2026年度'),
        IndustryFieldDef(key: 'entity', label: '核算主体', hint: '公司/项目部名称'),
        IndustryFieldDef(
          key: 'currency',
          label: '主要币种',
          defaultValue: 'CNY',
          options: ['CNY', 'USD', 'EUR', 'HKD', '多币种'],
        ),
        IndustryFieldDef(
          key: 'auditStatus',
          label: '复核/审计状态',
          defaultValue: '编制中',
          options: ['编制中', '内部复核', '外审中', '已封账'],
        ),
        IndustryFieldDef(key: 'reviewer', label: '复核人', hint: '财务主管/审计师'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '预算与核算口径确认', offsetDays: 5),
        MilestoneTemplate(title: '原始凭证与发票归集核验', offsetDays: 15),
        MilestoneTemplate(title: '三大报表与附注初稿', offsetDays: 25),
        MilestoneTemplate(title: '税务申报与税款核对', offsetDays: 32),
        MilestoneTemplate(title: '复核/外部审计配合', offsetDays: 45),
        MilestoneTemplate(title: '财务封账与电子凭证归档', offsetDays: 55),
      ],
      archiveChecklist: [
        '全部发票、银行回单及原始凭证已核对一致',
        '资产负债表、利润表、现金流量表终稿已签章',
        '完税证明与申报回执已完整保存',
        '会计电子档案命名规范并满足保存年限要求',
      ],
    ),

    // 4. 人事管理
    IndustryTemplate(
      id: 'hr',
      name: '人事管理',
      category: '政企与合规',
      shortCode: 'HR',
      description: '适用于专项招聘、绩效考核周期、组织调整、入转调离及劳动合同档案管理。',
      iconKey: 'people',
      accentColorValue: 0xFF0EA5E9,
      defaultFolders: [
        '01_制度方案与编制',
        '02_招聘与面试记录',
        '03_入转调离档案',
        '04_劳动合同与协议',
        '05_薪酬社保与考勤',
        '06_绩效复盘与封存',
      ],
      fields: [
        IndustryFieldDef(key: 'department', label: '涉及部门', hint: '全公司/研发中心等'),
        IndustryFieldDef(key: 'cycle', label: '业务周期', hint: '如 2026秋招 / 2026绩效'),
        IndustryFieldDef(
          key: 'sensitivity',
          label: '涉密等级',
          defaultValue: '受控',
          options: ['普通', '内部', '受控', '绝密'],
        ),
        IndustryFieldDef(key: 'owner', label: '负责 HR', hint: '姓名'),
        IndustryFieldDef(key: 'headcount', label: '涉及人数', hint: '人数/岗位数'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '人事方案与编制审批', offsetDays: 5),
        MilestoneTemplate(title: '执行推进与过程记录', offsetDays: 20),
        MilestoneTemplate(title: '合同/考核结果核验签署', offsetDays: 35),
        MilestoneTemplate(title: '周期复盘与人事档案封存', offsetDays: 45),
      ],
      archiveChecklist: [
        '审批单、合同扫描件及签收记录齐全',
        '薪酬/绩效核算表已双人复核无误',
        '敏感个人隐私资料已妥善分级存放',
      ],
    ),

    // 5. 杂志报刊编辑
    IndustryTemplate(
      id: 'editorial',
      name: '杂志报刊编辑',
      category: '出版与媒体',
      shortCode: 'EDT',
      description: '适用于期刊、报纸、专题特刊的选题策划、采编约稿、三审三校、排版与付印归档。',
      iconKey: 'newspaper',
      accentColorValue: 0xFFF59E0B,
      defaultFolders: [
        '01_选题策划与版面规划',
        '02_约稿与作者原稿',
        '03_三审三校修改稿',
        '04_图片与版权素材',
        '05_排版工程与清样PDF',
        '06_付印终版与样刊归档',
      ],
      fields: [
        IndustryFieldDef(key: 'issueNo', label: '刊号/期号', hint: '如 第128期 / 2026年12月刊'),
        IndustryFieldDef(key: 'section', label: '栏目/专题', hint: '封面专题/深度报道'),
        IndustryFieldDef(key: 'editor', label: '责任编辑', hint: '姓名'),
        IndustryFieldDef(key: 'printDeadline', label: '下厂截稿日', hint: 'YYYY-MM-DD'),
        IndustryFieldDef(
          key: 'channel',
          label: '发行方式',
          defaultValue: '纸媒+数字版',
          options: ['纸媒印刷', '数字刊物', '纸媒+数字版'],
        ),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '选题会定题与约稿分配', offsetDays: 3),
        MilestoneTemplate(title: '全部原稿与配图回收', offsetDays: 12),
        MilestoneTemplate(title: '初审复审与稿件编修', offsetDays: 18),
        MilestoneTemplate(title: '版式设计与图文排版', offsetDays: 23),
        MilestoneTemplate(title: '三校核红与终审签发', offsetDays: 27),
        MilestoneTemplate(title: '付印出刊与电子样刊归档', offsetDays: 30),
      ],
      archiveChecklist: [
        '三审三校签字单及版权/图片授权书齐全',
        '印刷厂终版 PDF（含出血线与字体转曲）已归档',
        '排版源文件（InDesign/AI 等）及链接素材已打包',
        '样刊与数字发行版本已留存',
      ],
    ),

    // 6. 医学项目
    IndustryTemplate(
      id: 'medical',
      name: '医学项目',
      category: '专业实务',
      shortCode: 'MED',
      description: '适用于临床研究、病例资料整理、医学影像、伦理合规与随访统计分析项目管理。',
      iconKey: 'medical_services',
      accentColorValue: 0xFFEF4444,
      defaultFolders: [
        '01_伦理审批与批件',
        '02_临床方案与SOP',
        '03_脱敏病例与影像资料',
        '04_随访数据与统计分析',
        '05_质控记录与不良事件',
        '06_临床总结与归档',
      ],
      fields: [
        IndustryFieldDef(key: 'ethicsNo', label: '伦理批件号', hint: 'IRB/EC 编号'),
        IndustryFieldDef(key: 'department', label: '科室/研究中心', hint: '医院与科室'),
        IndustryFieldDef(key: 'leadDoctor', label: '项目负责人', hint: '主任医师/PI'),
        IndustryFieldDef(
          key: 'anonymized',
          label: '隐私脱敏状态',
          defaultValue: '已脱敏',
          options: ['待脱敏', '部分脱敏', '已脱敏'],
        ),
        IndustryFieldDef(key: 'sampleSize', label: '目标病例/样本量', hint: '如 N=200'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '伦理审查通过与方案备案', offsetDays: 14),
        MilestoneTemplate(title: 'CRF 表格与数据采集规范确立', offsetDays: 25),
        MilestoneTemplate(title: '病例入组与影像/检验资料收集', offsetDays: 90),
        MilestoneTemplate(title: '中期数据质控与随访核查', offsetDays: 120),
        MilestoneTemplate(title: '生物统计分析与图表输出', offsetDays: 150),
        MilestoneTemplate(title: '总结报告定稿与临床档案封存', offsetDays: 170),
      ],
      archiveChecklist: [
        '伦理批件、知情同意书模板及版本记录齐全',
        '所有共享/归档病例及 DICOM 影像已严格去除敏感身份信息',
        '统计原始数据、分析代码与结果报告可追溯',
        '不良事件(AE/SAE)及质控核查记录完整闭环',
      ],
    ),

    // 7. 档案管理
    IndustryTemplate(
      id: 'archives',
      name: '档案管理',
      category: '政企与合规',
      shortCode: 'ARC',
      description: '适用于全宗整理、纸质数字化扫描、编目著录、鉴定销毁与永久移交归档。',
      iconKey: 'inventory_2',
      accentColorValue: 0xFF78716C,
      defaultFolders: [
        '01_收集与移交清册',
        '02_分类组卷与整理',
        '03_数字化扫描原件',
        '04_编目著录与检索目录',
        '05_鉴定与利用借阅记录',
        '06_验收与永久移交包',
      ],
      fields: [
        IndustryFieldDef(key: 'fondsNo', label: '全宗号', hint: '机构全宗代码'),
        IndustryFieldDef(key: 'archiveNo', label: '档号范围', hint: '如 2026-YJ-001~050'),
        IndustryFieldDef(
          key: 'retention',
          label: '保管期限',
          defaultValue: '永久',
          options: ['永久', '30年', '10年', '定期'],
        ),
        IndustryFieldDef(
          key: 'securityLevel',
          label: '密级',
          defaultValue: '内部',
          options: ['公开', '内部', '秘密', '机密'],
        ),
        IndustryFieldDef(key: 'year', label: '归档年度', hint: '如 2026'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '文件收集与移交清册核对', offsetDays: 7),
        MilestoneTemplate(title: '分类组卷与页码编制', offsetDays: 18),
        MilestoneTemplate(title: '数字化高清扫描与图像质检', offsetDays: 35),
        MilestoneTemplate(title: '目录著录与条目挂接', offsetDays: 45),
        MilestoneTemplate(title: '档案验收与永久入库封存', offsetDays: 55),
      ],
      archiveChecklist: [
        '移交清册、卷内目录与备考表齐全一致',
        '扫描件分辨率、清晰度及双层 PDF/TIFF 校验通过',
        '档案完整性校验码（SHA-256）已生成并核验',
      ],
    ),

    // 8. 刑事民事案件
    IndustryTemplate(
      id: 'legal',
      name: '刑事民事案件',
      category: '专业实务',
      shortCode: 'LAW',
      description: '适用于民事、刑事、行政与仲裁案件的证据目录、法律文书、庭审期限与结案归档。',
      iconKey: 'gavel',
      accentColorValue: 0xFF8B5CF6,
      defaultFolders: [
        '01_委托手续与主体材料',
        '02_起诉状与法律文书',
        '03_证据目录与证据原件',
        '04_庭审笔录与代理意见',
        '05_裁判文书与调解书',
        '06_执行与结案卷宗',
      ],
      fields: [
        IndustryFieldDef(key: 'caseNo', label: '案号', hint: '如 (2026)京01民初XXX号'),
        IndustryFieldDef(
          key: 'caseType',
          label: '案件类型',
          defaultValue: '民事案件',
          options: ['民事案件', '刑事案件', '行政案件', '商事仲裁', '非诉专项'],
        ),
        IndustryFieldDef(key: 'court', label: '审理法院/办案机关', hint: '法院/检察院/仲裁委'),
        IndustryFieldDef(key: 'client', label: '委托人/当事人', hint: '姓名或企业名'),
        IndustryFieldDef(key: 'counsel', label: '主办律师', hint: '姓名'),
        IndustryFieldDef(key: 'statutoryDeadline', label: '关键法定期限', hint: '举证期/上诉期/管辖异议期'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '接案审查、利益冲突检索与签约', offsetDays: 3),
        MilestoneTemplate(title: '证据固定、核验与证据目录编制', offsetDays: 14),
        MilestoneTemplate(title: '诉状/辩护方案定稿与立案提交', offsetDays: 21),
        MilestoneTemplate(title: '庭前质证与庭审提纲准备', offsetDays: 40),
        MilestoneTemplate(title: '开庭审理与代理词/辩护词提交', offsetDays: 50),
        MilestoneTemplate(title: '裁判文书签收、上诉评估与结案归档', offsetDays: 75),
      ],
      archiveChecklist: [
        '委托合同、授权委托书及身份/主体证明原件扫描齐备',
        '全套证据目录、证据原件/电子存证哈希已留存',
        '全部提交文书、庭审笔录及法院送达回证完整',
        '生效判决/裁定/调解书已归入结案卷宗并完成卷宗封存',
      ],
    ),

    // 9. 小说创作
    IndustryTemplate(
      id: 'novel',
      name: '小说创作',
      category: '文艺与内容',
      shortCode: 'NVL',
      description: '适用于长中短篇小说的世界观架构、人物小传、分章正文、修订润色与完本归档。',
      iconKey: 'menu_book',
      accentColorValue: 0xFF14B8A6,
      defaultFolders: [
        '01_世界观与总大纲',
        '02_人物设定卡与关系图',
        '03_分章正文稿件',
        '04_考据资料与灵感笔记',
        '05_修订批注与外审意见',
        '06_完本定稿与出版包',
      ],
      fields: [
        IndustryFieldDef(key: 'genre', label: '题材风格', hint: '科幻/悬疑/奇幻/现实/历史'),
        IndustryFieldDef(key: 'targetWords', label: '目标字数', hint: '如 30万字'),
        IndustryFieldDef(key: 'platform', label: '连载/出版渠道', hint: '平台或出版社'),
        IndustryFieldDef(
          key: 'pov',
          label: '叙事视角',
          defaultValue: '第三人称限知',
          options: ['第一人称', '第三人称限知', '第三人称全知', '多视角切换'],
        ),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '核心梗概、世界观与人物设定', offsetDays: 10),
        MilestoneTemplate(title: '分卷大纲与前三章试写', offsetDays: 25),
        MilestoneTemplate(title: '第一卷正文完稿', offsetDays: 60),
        MilestoneTemplate(title: '全书初稿完成', offsetDays: 120),
        MilestoneTemplate(title: '通读精修、逻辑校对与润色', offsetDays: 150),
        MilestoneTemplate(title: '终稿排版与完本归档', offsetDays: 165),
      ],
      archiveChecklist: [
        '全书最终定稿（Markdown/DOCX/EPUB）已核对无缺章错序',
        '世界观设定集、人物年表及关键考据资料完整留存',
        '封面设计、签约/版权协议及发布记录已归档',
      ],
    ),

    // 10. 漫画创作
    IndustryTemplate(
      id: 'comic',
      name: '漫画创作',
      category: '文艺与内容',
      shortCode: 'CMC',
      description: '适用于页漫、条漫及绘本的脚本分集、人设场景、草图分镜、线稿上色与成稿导出。',
      iconKey: 'auto_stories',
      accentColorValue: 0xFFEC4899,
      defaultFolders: [
        '01_脚本与分集大纲',
        '02_角色与场景设定',
        '03_草图与分镜稿',
        '04_线稿与勾线工程',
        '05_上色网点与特效',
        '06_嵌字校对与成稿导出',
      ],
      fields: [
        IndustryFieldDef(
          key: 'format',
          label: '画面规格',
          defaultValue: '彩色条漫',
          options: ['黑白页漫', '彩色页漫', '彩色条漫', '绘本/短篇'],
        ),
        IndustryFieldDef(key: 'episodes', label: '预计话数/页数', hint: '如 24话 / 180页'),
        IndustryFieldDef(key: 'canvasSpec', label: '画布与DPI规格', hint: '如 300dpi B4 / 宽800px'),
        IndustryFieldDef(key: 'platform', label: '刊载/发行平台', hint: '平台或杂志名'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '故事脚本与角色三视图定稿', offsetDays: 10),
        MilestoneTemplate(title: '分镜草图评审通过', offsetDays: 20),
        MilestoneTemplate(title: '线稿与背景清稿完成', offsetDays: 35),
        MilestoneTemplate(title: '上色/网点与光影氛围完成', offsetDays: 50),
        MilestoneTemplate(title: '台词嵌字、校对与成稿归档', offsetDays: 60),
      ],
      archiveChecklist: [
        '全部可编辑源文件（CSP/PSD）与字体包已归集',
        '无字版成图与含台词成稿图已分开整理',
        '印刷 CMYK / 平台发布 RGB 导出件均已验收',
      ],
    ),

    // 11. 艺术创作
    IndustryTemplate(
      id: 'art',
      name: '艺术创作',
      category: '文艺与内容',
      shortCode: 'ART',
      description: '适用于架上绘画、数字插画、雕塑装置、摄影及个展策展的过程记录与成品归档。',
      iconKey: 'palette',
      accentColorValue: 0xFFD97706,
      defaultFolders: [
        '01_创作构思与草图',
        '02_视觉参考与灵感库',
        '03_过程记录与工程文件',
        '04_高清成品图与原片',
        '05_布展方案与策展文案',
        '06_作品集与授权记录',
      ],
      fields: [
        IndustryFieldDef(key: 'medium', label: '创作媒介', hint: '油画/数字绘画/综合材料/摄影'),
        IndustryFieldDef(key: 'dimensions', label: '尺寸/分辨率', hint: '如 120×90cm / 8000×6000px'),
        IndustryFieldDef(key: 'exhibition', label: '展览/委托方', hint: '画廊/机构/个人项目'),
        IndustryFieldDef(key: 'edition', label: '版数与版权说明', hint: '原作唯一/限量版数'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '主题构思与小稿/色彩测试', offsetDays: 7),
        MilestoneTemplate(title: '主体创作与阶段性记录', offsetDays: 25),
        MilestoneTemplate(title: '细节精修与材质/色彩定稿', offsetDays: 40),
        MilestoneTemplate(title: '高清翻拍/输出与布展落地', offsetDays: 52),
        MilestoneTemplate(title: '作品说明与高清母版归档', offsetDays: 60),
      ],
      archiveChecklist: [
        '无损高清成品母版（TIFF/PNG/RAW）已完整留存',
        '创作过程关键节点记录及文案/尺寸铭牌信息齐全',
        '展览/收藏/商业授权文件已归档',
      ],
    ),

    // 12. 动画项目
    IndustryTemplate(
      id: 'animation',
      name: '动画项目',
      category: '影视与互动',
      shortCode: 'ANM',
      description: '适用于二维/三维动画短片与番剧的剧本、美术设定、分镜(Storyboard)、原画及后期合成管理。',
      iconKey: 'movie',
      accentColorValue: 0xFF7C3AED,
      defaultFolders: [
        '01_剧本与分集大纲',
        '02_角色场景与美术设定',
        '03_分镜(Storyboard)与动态分镜',
        '04_原画动画与工程文件',
        '05_配音音效与原创配乐',
        '06_后期合成调色与母带成片',
      ],
      fields: [
        IndustryFieldDef(
          key: 'style',
          label: '制作形式',
          defaultValue: '2D动画',
          options: ['2D动画', '3D动画', '三渲二', '定格动画', '动态图形(MG)'],
        ),
        IndustryFieldDef(key: 'runtime', label: '片长/集数', hint: '如 12分钟短片 / 12集'),
        IndustryFieldDef(key: 'spec', label: '画幅与帧率', hint: '如 1920×1080 24fps / 4K'),
        IndustryFieldDef(key: 'director', label: '导演/制片', hint: '姓名'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '剧本定稿与分场表确认', offsetDays: 10),
        MilestoneTemplate(title: '角色/场景/色彩脚本设定锁定', offsetDays: 25),
        MilestoneTemplate(title: '文字分镜、画面分镜与 Animatic 评审', offsetDays: 42),
        MilestoneTemplate(title: 'Layout、原画与中期动画制作', offsetDays: 85),
        MilestoneTemplate(title: '配音、拟音与配乐混音', offsetDays: 105),
        MilestoneTemplate(title: '后期合成、调色与成片母带归档', offsetDays: 120),
      ],
      archiveChecklist: [
        '最终分镜表、摄影表与美术设定集已定稿留存',
        '关键工程文件及渲染分层素材目录清晰可追溯',
        '成片母带（无字幕纯净版 + 字幕版 + 分轨音频）已核验',
      ],
    ),

    // 13. 游戏项目
    IndustryTemplate(
      id: 'game',
      name: '游戏项目',
      category: '影视与互动',
      shortCode: 'GAM',
      description: '适用于独立游戏与商业游戏的策划文档(GDD)、数值关卡、原画UI、3D资产、音频与构建归档。',
      iconKey: 'sports_esports',
      accentColorValue: 0xFF2563EB,
      defaultFolders: [
        '01_立项与核心策划(GDD)',
        '02_数值系统与经济模型',
        '03_剧情世界观与关卡设计',
        '04_原画概念与UI设计',
        '05_3D模型动画与特效资产',
        '06_音频音效与配乐',
        '07_程序构建与QA测试包',
        '08_宣发物料与上线归档',
      ],
      fields: [
        IndustryFieldDef(key: 'genre', label: '游戏品类', hint: 'RPG/动作/肉鸽/策略/视觉小说'),
        IndustryFieldDef(
          key: 'engine',
          label: '开发引擎',
          defaultValue: 'Unity',
          options: ['Unity', 'Unreal Engine', 'Godot', '自研引擎', '其他'],
        ),
        IndustryFieldDef(key: 'platforms', label: '目标平台', hint: 'PC / Android / 主机'),
        IndustryFieldDef(
          key: 'phase',
          label: '当前阶段',
          defaultValue: '立项原型',
          options: ['立项原型', '垂直切片(VS)', 'Alpha', 'Beta', '正式上线', '长线运营'],
        ),
        IndustryFieldDef(key: 'producer', label: '制作人/主策', hint: '姓名'),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '立项评审与核心玩法原型(Prototype)', offsetDays: 14),
        MilestoneTemplate(title: '美术风格定调与垂直切片(Vertical Slice)', offsetDays: 45),
        MilestoneTemplate(title: 'Alpha 核心系统与美术资产完备', offsetDays: 95),
        MilestoneTemplate(title: 'Beta 全流程测试、性能优化与数值平衡', offsetDays: 135),
        MilestoneTemplate(title: '商店页素材准备与正式版本发布', offsetDays: 160),
        MilestoneTemplate(title: '发布版本构建包、策划终稿与资产归档', offsetDays: 175),
      ],
      archiveChecklist: [
        '最终策划案(GDD)、数值配置表与剧情文本终版已同步',
        '核心美术源文件、UI 规范与外部素材授权清单齐全',
        '正式发布版安装包、符号表及版本发布说明已封存',
      ],
    ),

    // 14. 通用项目
    IndustryTemplate(
      id: 'general',
      name: '通用项目',
      category: '通用',
      shortCode: 'PRJ',
      description: '简洁百搭的通用项目结构，适合个人事务、跨界合作或尚未细分行业的各类项目。',
      iconKey: 'folder',
      accentColorValue: 0xFF52525B,
      defaultFolders: [
        '01_规划与方案',
        '02_核心文档与资料',
        '03_过程稿件与素材',
        '04_会议纪要与沟通',
        '05_最终交付与归档',
      ],
      fields: [
        IndustryFieldDef(key: 'owner', label: '负责人', hint: '姓名'),
        IndustryFieldDef(key: 'stakeholder', label: '合作方/对象', hint: '机构或个人'),
        IndustryFieldDef(key: 'priority', label: '优先级', defaultValue: '普通', options: ['低', '普通', '高', '紧急']),
      ],
      defaultMilestones: [
        MilestoneTemplate(title: '项目启动与目标规划', offsetDays: 7),
        MilestoneTemplate(title: '核心阶段成果评审', offsetDays: 21),
        MilestoneTemplate(title: '收尾核验与完成归档', offsetDays: 35),
      ],
      archiveChecklist: [
        '最终成果文件已整理至交付目录',
        '关键规划记录与过程文档完整',
        '项目总结已填写并确认封存',
      ],
    ),
  ];

  static IndustryTemplate byId(String id, List<IndustryTemplate> customTemplates) {
    for (final t in customTemplates) {
      if (t.id == id) return t;
    }
    for (final t in all) {
      if (t.id == id) return t;
    }
    return all.last;
  }
}
