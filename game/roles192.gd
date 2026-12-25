extends RefCounted
# Original non-human avatars. IDs are part of the LAN protocol.
const NAMES:=["弧光","重岩","流风","森语","星弦","霜棱"]
const TINT:=["ea864e","4e98d7","1dafa6","7aaa58","9768db","48bdde"]
const HALO:=["ffcf73","84deff","87ffe4","c1ff92","efbbff","c4faff"]
const HP:=[240,265,220,240,225,235]
const GUARD:=[80,95,70,75,85,85]
const ABILITIES:=[["弹跳球","火箭筒"],["震地","铁壁"],["疾行","隐身"],["复苏","超频"],["裂解","电磁波"],["造墙","冰爆"]]
const DELAY:=[[16.,24.],[15.,26.],[13.,24.],[22.,25.],[18.,22.],[21.,17.]]
const SUMMARY:=[
 ["弹跳球   弹跳后引爆，震碎周围掩体","火箭筒   切换后按开火，命中释放冲击波","专长   爆破范围更大"],
 ["震地   震碎近处脆弱物件，击退对手","铁壁   立即获得额外护盾","专长   耐久最高，适合正面对决"],
 ["疾行   大幅提高 6 秒移动速度","隐身   短暂隐形，攻击后解除","专长   护盾提前开始恢复"],
 ["复苏   持续恢复生命，受到伤害也有效","超频   5 秒内射击加快且不消耗弹药","专长   每次击败对手恢复 45 生命"],
 ["裂解   6 秒内命中脆弱物件会引发连锁破坏","电磁波   震碎周围窗格并削减对手护盾","专长   换弹时间缩短"],
 ["造墙   在前方立起一面可破坏的能量屏","冰爆   冻结脆弱掩体并减缓对手行动 3 秒","专长   护盾恢复速度更快"]]
static func title(id:int)->String:return NAMES[clampi(id,0,NAMES.size()-1)]
static func span(id:int,k:int)->float:return DELAY[id][k]
static func reload_time(id:int)->float:return 1.41 if id==4 else 1.90
static func scaled(id:int)->float:return 1.17 if id==0 else 1.
static func colour(id:int)->Color:return Color(TINT[id])
static func glow(id:int)->Color:return Color(HALO[id])
