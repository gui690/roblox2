-- UI: pequenos ajudantes para criar interface por código.
local UI = {}

UI.FONT = Enum.Font.GothamBold
UI.DARK = Color3.fromRGB(20, 20, 30)

-- make("Frame", { Size = ..., Parent = ... }, { filhos })
function UI.make(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UI.corner(radius: number?): UICorner
	return UI.make("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

function UI.stroke(color: Color3?, thickness: number?): UIStroke
	return UI.make("UIStroke", { Color = color or Color3.new(1, 1, 1), Thickness = thickness or 1.5, Transparency = 0.6 })
end

return UI
