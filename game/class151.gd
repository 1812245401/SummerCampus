extends RefCounted

# A compact, optional discussion. Choices are online neither in origin nor
# in operation: all material and all responses are authored in this build.
const DISCUSSION=[
	{
		"tag":"换根","question":"a² + b² + 1 = 3ab，a、b 都是正整数，2 ≤ a ≤ b。固定 a，把 b 看成二次方程的一个根。另一个根 c 是什么？",
		"options":["c = 3b − a","c = 3a − b","c = a − b"],"answer":1,
		"miss":["你固定了 b。这一次，先固定 a。","","这样 c 不会为正，不能继续找正整数解。"],
		"hint":"把它写成 t² − 3at + a² + 1 = 0。两根的和是 3a。",
		"reply":"对。把 b 换成 3a − b，等式还是成立。",
		"screen":"t² − 3at + a² + 1 = 0\n     b + c = 3a"
	},
	{
		"tag":"定位","question":"令 f(t) = t² − 3at + a² + 1。已知 b ≥ a。哪一组符号可以把新根 c 夹在 0 和 a 之间？",
		"options":["f(0) > 0，f(a) < 0","f(0) = 0，f(a) > 0","f(0) < 0，f(a) < 0"],"answer":0,
		"miss":["","代入 t=0 后还剩 a² + 1，不是零。","同号还不能保证中间有根。把 t=0 再代一次。"],
		"hint":"f(0) = a² + 1，f(a) = 1 − a²。这里 a 至少是 2。",
		"reply":"不错。因为 b ≥ a，落在区间里的只能是 c。",
		"screen":"f(0) > 0   ·   f(a) < 0\n         0 < c < a"
	},
	{
		"tag":"下降","question":"从 (a,b) 到 (c,a)，小的那个数每一步都在变小。降到 a=1 后，哪些正整数对是这条链的起点？",
		"options":["只有 (1, 1)","(1, 2) 与 (1, 3)","(1, 1) 与 (1, 2)"],"answer":2,
		"miss":["代回去，(1,2) 也成立。你少看了一个根。","(1,3) 的左边是 11，右边是 9。",""],
		"hint":"当 a=1，式子化为 (b−1)(b−2)=0。",
		"reply":"这就够了。把刚才的步骤倒过来，所有正整数解都能找回来。",
		"screen":"(1,1) → (1,2) → (2,5)\n  → (5,13) → (13,34)"
	}
]
const RESPONSE={
	"question":"你正对一面墙，原地拍手，0.20 秒后听到墙面返回的回声。取声速 340 米 / 秒。哪一式是你离墙的距离？",
	"options":["340 × 0.20","340 × 0.20 ÷ 2","340 ÷ 0.20"],"answer":1,
	"miss":["68 米没算错，是来回的。你站在哪一头？","","速度乘时间才是路程，再看看声波跑了几段。"],
	"hint":"去的时候走一段，回来又走了同样长的一段。","reply":"34 米。听到了吗？一声是你，另一声是墙。",
	"screen":"你  ── 34 m ──→  墙\n你  ←── 34 m ──  墙"
}
