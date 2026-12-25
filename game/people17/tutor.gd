extends RefCounted
# Key by chalk id so rearranging classroom assignments cannot swap solutions.
const SOLUTIONS={
 "A1":["160 种","按圆周顺序记三个间隔。锐角要求每段小于 10，且三段互异、和为 20。排序后只有 (3,8,9)、(4,7,9)、(5,6,9)、(5,7,8)。每组任选起点和顺序，每个三角形重复三次，所以是 4 × 20 × 6 ÷ 3。"],
 "A2":["a = 98/9","除以 x²，令 t = x + 1/x，得到 t² − 6t + a − 2 = 0。根成倒数对，两端相差 9 倍，所以是 1/3 和 3。对应 t = 10/3，另一个 t = 8/3。两者均大于 2，各给两个正根，再用乘积求 a。"],
 "A3":["最大值 65","BC 是直径。令 P 对应的半圆心角为 t，则 PB = 5|sin t|，PC = 5|cos t|，PA = |4sin t − 3cos t|。原式至多为 25|sin t| + 60|cos t|，由柯西不超过 65。正弦、余弦异号且绝对值比为 5 比 12 时取等。"],
 "A4":["最大值 12","记 u = abc，D 为三因式之积。三数是 x³ − 3x − u 的根，判别式给出 D² + 27u² = 108。于是 (D + 3u)² 不超过 108 × (1 + 1/3)。令 u = 1，此时有三个不同实根，排列使 D = 9 即取等。"],
 "B1":["最大值 1 + 4√2","设所求为 q。三数是 x³ − 5x² + qx − 1 的正根。若三根互异，稍增 q 仍有三个正根，所以最大时有重根 t。代入 2t + 1/t² = 5，得到 (2t − 1)(t² − 2t − 1) = 0。把两个正根代入 t² + 2/t 比较即可。"],
 "B2":["2/3","设 Q(x) = (x + 1)P(x) − 1。它至多九次，且在 1 到 9 处为零。代入 Q(−1) = −1，确定 Q(x) = (x − 1)…(x − 9)/10!。所以 P(11) = 1/6，P(12) = 1/2。"],
 "B3":["125 个","模 5 时余数为 ±2，模 13 时为 ±5。合并得每 65 个数中恰有 8、18、47、57 这四类。2026 = 31 × 65 + 11，最后一段还有一个余数 8，共 31 × 4 + 1。"],
 "B4":["最小值 12(1 + √2)/√13","设两条垂直半径长为 a、b。将一对正交单位向量代入椭圆方程可得 1/a² + 1/b² = 13/36，所以 ab 至少是 72/13。两直角边之和至少是 2√(ab)，斜边至少是 √(2ab)。两条半径分居斜率 ±1 的直线时同时取等。"],
 "B5":["42 种","从 1 起依次填。三行已填格数 a、b、c 必须满足 3 ≥ a ≥ b ≥ c ≥ 0。空表计 1，每个合法状态计数等于把一个正数减 1 后仍合法的各前态之和。依次得到 (2,2,2) 为 5，(3,2,1) 为 16，(3,3,1) 和 (3,2,2) 各 21，最终 42。"],
 "B6":["最小公约数 29","写 x = dm，y = dn，m、n 互素。代入得 d = 180(m + n)/(mn)，故 mn 整除 180。若 mn 至多为 90，d 至少为 360/√90，大于 29。若 mn = 180，最接近的互素因子为 9 和 20，故 d = 29，取 x = 261，y = 580。"],
 "C1":["2035","末尾零的个数等于阶乘中因子 5 的数量。405! 有 81 + 16 + 3 = 100 个。404! 只有 99 个，到 410! 已有 101 个。符合的是 405 到 409，这五个数的和为 2035。"],
 "C2":["S/π = 7/2","令 s = sin x，原式变成 2s(3 − s − 4s²) = 0，得到 0、3/4、−1。区间内第一组解为 0 和 π，第二组两个解的和为 π，最后一个为 3π/2。总和为 7π/2，记得再除以 π。"],
 "C3":["347 种","先数没有两个数相差 2 的选法。奇偶各排一列，每列 6 个，选 k 个不能相邻，方法数是从 7 − k 个中选 k 个。选 0 到 3 项分别有 1、6、10、4 种。两列共选四项有 6 × 4 × 2 + 10² = 148 种。用 495 减去 148。"],
 "C4":["最小值 16","焦点为 (1,0)。把 (1 + t cos θ, t sin θ) 代入抛物线方程，所得二次方程两根之差的绝对值为 4/sin²θ。垂直方向同理为 4/cos²θ。两弦和等于 4/(sin²θ cos²θ)，当两弦斜率为 ±1 时取最小值。"],
 "C5":["最大值 13","首一三次多项式的三阶差分为 6，所以 f(4) = 6 + 3f(3) − 3f(2) + f(1)，至多 13。令 f(0)、f(1)、f(2)、f(3) 依次为 1、1、−1、1，三阶差分恰为 6，插值得到符合条件的首一三次式。"]
}
var host:Node
var sheets:Array
func open(day:Node)->void:
 host=day
 sheets=day.g.site14.style16.chalk.pages
 menu()
func menu()->void:
 var ui=host.ui
 ui.page("math17","竞赛生   /   竞赛同学","哪道题？我这把还没打完。",865.)
 ui.words("“音游 这段我练了三十遍。黑板题？那个看一遍就行。”",23,ui.GOLD)
 for letter in ["A","B","C"]:
  var line:HBoxContainer=ui.row()
  for i in sheets.size():
   var id:String=sheets[i].id
   if id.begins_with(letter):ui.btn(line,"Ask"+id,id,explain.bind(i),122.)
 var row:HBoxContainer=ui.row()
 ui.btn(row,"MathClose","先让他打完",ui.close,225.,true)
func explain(i:int)->void:
 var ui=host.ui
 var sheet:Dictionary=sheets[i]
 var notes:Array=SOLUTIONS[sheet.id]
 ui.page("math_sol17","竞赛同学   /   黑板 "+sheet.id,"一边打，一边讲",880.)
 ui.words("".join(sheet.lines),25)
 ui.hr()
 ui.words(notes[1],24)
 ui.words("答案    "+notes[0],27,ui.GOLD)
 var line:HBoxContainer=ui.row()
 ui.btn(line,"AllMath","换一道",menu,196.)
 ui.btn(line,"NextMath","下一题",explain.bind((i+1)%sheets.size()),190.)
 ui.btn(line,"SolveClose","听懂了",ui.close,196.,true)
