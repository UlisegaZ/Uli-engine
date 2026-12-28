package online;

import backend.MusicBeatSubstate;
import backend.Paths;
import backend.ui.MiuixUI;
import backend.ui.MiuixUI.MiuixButton;
import backend.ui.PsychUIInputText;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.group.FlxGroup;
import online.OnlineGlobalBanner;
import online.OnlineUiKit;

using StringTools;

typedef OnlineUiCfgItem =
{
	var id:String;
	var label:String;
	@:optional var desc:String;
	@:optional var toggleLabel:String;
	var kind:String;
	var val:Bool;
}

typedef OnlineUiSlot =
{
	var id:String;
	var label:String;
	@:optional var btnLabel:String;
}

typedef OnlineUiRowAction =
{
	var id:String;
	var label:String;
	@:optional var confirmTitle:String;
	@:optional var confirmBody:String;
	@:optional var confirmLabel:String;
	@:optional var pendingNotice:String;
}

@:access(online.OnlineManager)
class OnlineServerExt
{
	public static var extCfg(default, null):Array<OnlineUiCfgItem> = [];
	public static var srvSlot(default, null):Null<OnlineUiSlot> = null;
	public static var srvRowAction(default, null):Null<OnlineUiRowAction> = null;
	public static var srvViewData(default, null):Dynamic = null;
	public static var onUiSyncUpdated:Void->Void = null;
	public static var onUiViewUpdated:Dynamic->Void = null;

	public static function computeClientSig(ver:String, commitShort:String, srcHash:String, plat:String):String
	{
		return '';
	}

	public static inline function hasRoomRowExtra():Bool
	{
		return OnlineManager.connected && !OnlineManager.isLanMode && OnlineManager.isLoggedIn() && srvRowAction != null && srvRowAction.id != null;
	}

	public static function resetSession(notify:Bool = false)
	{
		extCfg = [];
		srvSlot = null;
		srvRowAction = null;
		srvViewData = null;
		if (notify && onUiSyncUpdated != null) onUiSyncUpdated();
	}

	public static function sendUiSet(id:String, val:Bool):Void
	{
		if (OnlineManager.connected && !OnlineManager.isLanMode && id != null && id.length > 0)
			OnlineManager.sendJson({t: 'uiSet', id: id, val: val});
	}

	public static function requestUiView(tab:String = '', query:String = ''):Void
	{
		if (OnlineManager.connected && !OnlineManager.isLanMode)
			OnlineManager.sendJson({t: 'uiView', tab: tab != null ? tab : '', q: query != null ? query : ''});
	}

	public static function sendUiAct(act:String, ref:String = '', input:String = '', tab:String = '', query:String = ''):Void
	{
		if (OnlineManager.connected && !OnlineManager.isLanMode)
			OnlineManager.sendJson({t: 'uiAct', act: act, ref: ref, input: input, tab: tab, q: query});
	}

	public static function handleServerMessage(t:String, msg:Dynamic):Bool
	{
		switch (t)
		{
			case 'uiSync':
				extCfg = [];
				if (Std.isOfType(msg.cfg, Array))
				{
					for (rawC in (cast msg.cfg : Array<Dynamic>))
					{
						if (rawC != null && rawC.id != null)
							extCfg.push(cast rawC);
					}
				}
				srvSlot = (msg.slot != null && msg.slot.id != null) ? cast msg.slot : null;
				srvRowAction = (msg.rowAction != null && msg.rowAction.id != null) ? cast msg.rowAction : null;
				if (onUiSyncUpdated != null) onUiSyncUpdated();
				return true;

			case 'uiData':
				srvViewData = msg;
				if (onUiViewUpdated != null) onUiViewUpdated(msg);
				return true;

			case 'uiNotice':
				var resMsg:String = msg.message != null ? Std.string(msg.message) : '';
				if (resMsg.length > 0)
					OnlineGlobalBanner.show(resMsg, msg.ok != true);
				if (msg.ok == false && resMsg.length > 0 && OnlineManager.onErrorMessage != null)
					OnlineManager.onErrorMessage(resMsg);
				return true;

			default:
				return false;
		}
	}

	public static function setOnExtUpdated(cb:Void->Void):Void->Void
	{
		var prev = onUiSyncUpdated;
		onUiSyncUpdated = function()
		{
			if (prev != null) prev();
			if (cb != null) cb();
		};
		return prev;
	}

	public static function restoreOnExtUpdated(prev:Void->Void)
	{
		onUiSyncUpdated = prev;
	}

	public static function attachAuthHeaderControls(
		openSub:MusicBeatSubstate->Void,
		pauseUpdate:Void->Void,
		grp:FlxGroup,
		mx:Float,
		mw:Float,
		my:Float,
		cam:FlxCamera
	)
	{
		if (grp == null) return;
		var hasCfg:Bool = (extCfg != null && extCfg.length > 0);
		var hasSlot:Bool = (srvSlot != null && srvSlot.id != null);
		if (!hasCfg && !hasSlot) return;

		var pillRightX:Float = mx + mw - 70;
		var pillY:Float = my + 20;

		if (hasSlot)
		{
			var slotW = 84;
			var slotBtnLabel:String = (srvSlot.btnLabel != null && Std.string(srvSlot.btnLabel).trim().length > 0) ? Std.string(srvSlot.btnLabel) : srvSlot.label;
			pillRightX -= slotW;
			var hubBtn = new MiuixButton(pillRightX, pillY, slotW, 26, slotBtnLabel, function()
			{
				PsychUIInputText.focusOn = null;
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
				if (pauseUpdate != null) pauseUpdate();
				if (openSub != null) openSub(new online.substates.OnlineServerViewSubState());
			}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 13, 11, cam);
			grp.add(hubBtn);
			pillRightX -= 8;
		}

		if (hasCfg)
		{
			var cfg = extCfg[0];
			var isOn = (cfg.val == true);
			var baseLbl:String = (cfg.toggleLabel != null && Std.string(cfg.toggleLabel).trim().length > 0) ? Std.string(cfg.toggleLabel) : (cfg.label != null ? cfg.label : cfg.id);
			var lbl = baseLbl + ': ' + (isOn ? 'ON' : 'OFF');
			var togW = 116;
			pillRightX -= togW;
			var togBtn = new MiuixButton(pillRightX, pillY, togW, 26, lbl, function()
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
				sendUiSet(cfg.id, !isOn);
			}, isOn ? OnlineUiKit.ACCENT_GREEN_BG : OnlineUiKit.BTN_SECONDARY, isOn ? OnlineUiKit.ACCENT_GREEN : OnlineUiKit.BTN_SECONDARY_HOVER, isOn ? OnlineUiKit.ACCENT_GREEN_TXT : OnlineUiKit.TXT_PRIMARY, 13, 10, cam);
			grp.add(togBtn);
		}
	}

	public static function attachAccountSettingRows(
		grp:FlxGroup,
		mx:Float,
		mw:Float,
		curY:Float,
		innerW:Int,
		cam:FlxCamera
	):Float
	{
		if (grp == null || extCfg == null || extCfg.length == 0) return curY;
		for (item in extCfg)
		{
			if (item == null || item.id == null) continue;
			var itemId:String = item.id;
			var curVal = (item.val == true);
			var itemLabel:String = item.label != null ? item.label : itemId;
			var itemDesc:String = item.desc != null ? item.desc.trim() : '';

			grp.add(OnlineUiKit.makeGlassPanel(mx + 28, curY, innerW, 60, OnlineUiKit.BG_INSET, 14, OnlineUiKit.BORDER_SUBTLE, 1.0, false, cam));
			if (itemDesc.length > 0)
			{
				grp.add(MiuixUI.makeText(mx + 42, curY + 10, innerW - 146, itemLabel, 14, OnlineUiKit.TXT_PRIMARY, true, LEFT, cam));
				grp.add(MiuixUI.makeText(mx + 42, curY + 32, innerW - 146, itemDesc, 10, OnlineUiKit.TXT_MUTED, false, LEFT, cam));
			}
			else
			{
				grp.add(MiuixUI.makeText(mx + 42, curY + 20, innerW - 146, itemLabel, 14, OnlineUiKit.TXT_PRIMARY, true, LEFT, cam));
			}

			var togBtn = new MiuixButton(mx + mw - 28 - 96, curY + 13, 82, 34, curVal ? 'ON' : 'OFF', function()
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
				sendUiSet(itemId, !curVal);
			}, curVal ? OnlineUiKit.ACCENT_GREEN : OnlineUiKit.BTN_SECONDARY, curVal ? OnlineUiKit.ACCENT_GREEN_HOVER : OnlineUiKit.BTN_SECONDARY_HOVER, curVal ? 0xFFFFFFFF : OnlineUiKit.BTN_SECONDARY_TXT, 11, 12, cam);
			grp.add(togBtn);
			curY += 72;
		}
		return curY;
	}

	static function formatTemplate(tpl:String, roomId:String, roomTitle:String, hostName:String, playersLbl:String):String
	{
		if (tpl == null) return '';
		return tpl
			.replace('{room}', roomId != null ? roomId : '')
			.replace('{title}', roomTitle != null ? roomTitle : '')
			.replace('{host}', hostName != null ? hostName : '')
			.replace('{players}', playersLbl != null ? playersLbl : '');
	}

	public static function attachRoomListExtraButton(
		openSub:MusicBeatSubstate->Void,
		pauseUpdate:Void->Void,
		notify:String->Int->Void,
		hasOpenSub:Void->Bool,
		grp:FlxGroup,
		roomId:String,
		roomTitle:String,
		hostName:String,
		playersLbl:String,
		btnX:Float,
		ry:Float,
		btnW:Int,
		cam:FlxCamera
	)
	{
		if (grp == null || !hasRoomRowExtra() || roomId == null || roomId.length == 0) return;
		var ra = srvRowAction;
		var actId:String = ra.id;
		var btnLabel:String = (ra.label != null && Std.string(ra.label).trim().length > 0) ? Std.string(ra.label) : actId;
		var extraBtn = new MiuixButton(
			btnX, ry + 20, btnW, 42,
			btnLabel,
			function()
			{
				if (hasOpenSub != null && hasOpenSub()) return;
				PsychUIInputText.focusOn = null;
				if (pauseUpdate != null) pauseUpdate();
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.55);
				var cTitle = formatTemplate(ra.confirmTitle != null ? ra.confirmTitle : btnLabel, roomId, roomTitle, hostName, playersLbl);
				var cBody = formatTemplate(ra.confirmBody != null ? ra.confirmBody : '[$roomId]', roomId, roomTitle, hostName, playersLbl);
				var cConfirm = formatTemplate(ra.confirmLabel != null ? ra.confirmLabel : btnLabel, roomId, roomTitle, hostName, playersLbl);
				var pendingMsg = formatTemplate(ra.pendingNotice != null ? ra.pendingNotice : '', roomId, roomTitle, hostName, playersLbl);
				if (openSub != null)
				{
					openSub(new online.substates.OnlineConfirmSubState(cTitle, cBody, cConfirm, function(ok:Bool)
					{
						if (ok)
						{
							sendUiAct(actId, roomId.trim().toUpperCase(), '', 'rooms', '');
							if (notify != null && pendingMsg.length > 0)
								notify(pendingMsg, OnlineUiKit.ACCENT_RED_TXT);
						}
					}));
				}
			},
			0x4CEF4444, 0x72EF4444, 0xFFFEE2E2, 13, 12, cam
		);
		extraBtn.setGameGraphics(
			OnlineUiKit.getPanelGraphic(btnW, 42, 0x4CEF4444, 13, 0x99F87171, 1.1, false),
			OnlineUiKit.getPanelGraphic(btnW, 42, 0x72EF4444, 13, 0xCCFCA5A5, 1.2, false),
			0xFFFFFFFF, false
		);
		grp.add(extraBtn);
	}

	public static function getExtraEditorLabel():String
	{
		if (srvSlot != null && srvSlot.label != null)
		{
			var lbl = Std.string(srvSlot.label);
			if (lbl.length > 0) return lbl;
		}
		return null;
	}

	public static function tryOpenExtraEditor(selectedLabel:String, openSub:MusicBeatSubstate->Void, pauseUpdate:Void->Void):Bool
	{
		var lbl = getExtraEditorLabel();
		if (lbl != null && selectedLabel == lbl)
		{
			FlxG.mouse.visible = true;
			if (pauseUpdate != null) pauseUpdate();
			if (openSub != null) openSub(new online.substates.OnlineServerViewSubState());
			return true;
		}
		return false;
	}

	public static function resolveAvatarPath(u:String, h:String, pending:Bool):String
	{
		return '/api/avatar/' + StringTools.urlEncode(u) + '?v=' + StringTools.urlEncode(h);
	}

	public static function onNetMetric(ev:String, ?opts:Dynamic) {}

	public static function onTransferDiag(kind:String, summary:String, details:String) {}

	public static function onEngineDiag(kind:String, summary:String, details:String) {}
}
