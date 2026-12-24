extends StaticBody3D
## 可交互物件。kind 决定交互逻辑，由 main.gd 处理。

var kind := ""
var prompt := "交互"
var highlight_meshes: Array = []
