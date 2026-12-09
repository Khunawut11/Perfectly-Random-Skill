## Global API

### _G.ProfileStore.getProfile(player)
ดึง Profile ของผู้เล่นที่ออนไลน์อยู่
```lua
local profile = _G.ProfileStore.getProfile(player)
print(profile.Data.currency.coin)
```

### _G.ProfileStore.getOfflineProfile(userId)
ดึง Profile ของผู้เล่นที่ออฟไลน์อยู่ ใช้สำหรับแก้ไข Data โดยไม่ต้องให้ผู้เล่นออนไลน์
```lua
local profile = _G.ProfileStore.getOfflineProfile(123456789)
```

## ระบบ Extension

Extension คือ ModuleScript ที่วางไว้ใน Extensions folder
ProfileService จะ load และรัน Extension อัตโนมัติตอนเริ่มต้น

### เปิด/ปิด Extension
เลือก ModuleScript ใน Extensions folder แล้วไปที่ Properties panel
เพิ่ม Attribute ชื่อ `Enabled` ประเภท `bool` แล้วติ๊ก true/false

### Events ที่ Extension รองรับ

| Event | เมื่อไหร่ | Parameters |
|---|---|---|
| onProfileLoaded | Profile โหลดเสร็จ ผู้เล่นเข้าเกม | player, profile |
| onProfileRemoving | ผู้เล่นออกจากเกม | player, profile |

### สร้าง Extension ใหม่
สร้าง ModuleScript ใน Extensions folder แล้วเพิ่ม Attribute `Enabled = true`

```lua
return {
	onProfileLoaded = function(player, profile)
		-- โค้ดที่จะรันตอนผู้เล่นเข้าเกม
	end,

	onProfileRemoving = function(player, profile)
		-- โค้ดที่จะรันตอนผู้เล่นออกเกม
	end,
}
```

## Extensions ที่มีมาให้

### SyncGamepassAttributes
sync ownedGamepasses จาก Profile ออกมาเป็น Player Attribute อัตโนมัติตอนเข้าเกม
ทำให้เช็ค Gamepass ได้จากทุกที่โดยไม่ต้องดึง Profile

```lua
player:GetAttribute("VIPPass") -- true/false
```