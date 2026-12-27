package online.competitive;

import flixel.FlxG;
import flixel.effects.FlxFlicker;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

/**
 * Freeplay +FP / +RANK animated notification overlay.
 */
class FreeplayGainToast extends FlxSpriteGroup
{
	var _gainedText:FlxText = null;
	var _gainedRanksText:FlxText = null;
	var _tweens:Array<FlxTween> = [];
	var _timers:Array<FlxTimer> = [];
	var _fpShake:FlxTween = null;
	var _rkShake:FlxTween = null;
	var _onDone:Void->Void = null;
	var _destroyed:Bool = false;
	var _fpDone:Bool = false;
	var _rkDone:Bool = false;

	public function new(gainedFP:Int, climbedRanks:Int, ?onDone:Void->Void)
	{
		super(0, 0);
		_onDone = onDone;
		scrollFactor.set();

		var showFP:Bool = gainedFP > 0;
		var showRank:Bool = climbedRanks > 0;
		if (!showFP && !showRank)
		{
			visible = false;
			if (_onDone != null) _onDone();
			return;
		}
		_fpDone = !showFP;
		_rkDone = !showRank;

		var duckMusic:Bool = (FlxG.sound.music != null && FlxG.sound.music.playing);
		var restoreVol:Float = 0.7;
		if (duckMusic)
		{
			restoreVol = FlxMath.bound(FlxG.sound.music.volume, 0.45, 0.7);
			FlxG.sound.music.fadeOut(0.5, 0.2);
		}

		_gainedText = new FlxText(0, 0, 0, '+ 0FP');
		_gainedText.setFormat(null, 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		_gainedText.setPosition(FlxG.width - _gainedText.width - 50, FlxG.height - _gainedText.height - 50);
		_gainedText.visible = showFP;
		_gainedText.scrollFactor.set();
		add(_gainedText);

		_gainedRanksText = new FlxText(0, 0, 0, '+ 0 RANK');
		_gainedRanksText.setFormat(null, 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		var rankAnchorX:Float = showFP ? (_gainedText.x - _gainedRanksText.width - 50) : (FlxG.width - _gainedRanksText.width - 50);
		_gainedRanksText.setPosition(rankAnchorX, FlxG.height - _gainedRanksText.height - 50);
		_gainedRanksText.visible = showRank;
		_gainedRanksText.scrollFactor.set();
		add(_gainedRanksText);

		var musicRestored:Bool = false;
		var restoreMusic = function() {
			if (musicRestored || !duckMusic) return;
			musicRestored = true;
			if (FlxG.sound.music != null && FlxG.sound.music.playing)
				FlxG.sound.music.fadeIn(3, 0.2, restoreVol);
		};

		var checkFinish = function() {
			if (!_destroyed && _fpDone && _rkDone && _onDone != null)
				_onDone();
		};

		var repositionAll = function() {
			if (showFP)
				_gainedText.setPosition(FlxG.width - _gainedText.width - 50, FlxG.height - _gainedText.height - 50);
			if (showRank)
			{
				var rx:Float = showFP ? (_gainedText.x - _gainedRanksText.width - 50) : (FlxG.width - _gainedRanksText.width - 50);
				_gainedRanksText.setPosition(rx, FlxG.height - _gainedRanksText.height - 50);
			}
		};

		if (showFP)
		{
			var swagFP:Null<Int> = null;
			var endFP:Int = gainedFP;
			var fpTw = FlxTween.num(0, endFP, 1 + (Math.abs(endFP) * 0.02), {
				startDelay: 1,
				ease: FlxEase.quadOut,
				onComplete: function(_) {
					if (_destroyed) return;
					_gainedText.text = '+ ${endFP}FP';
					repositionAll();
					try { FlxG.sound.play(Paths.sound('confirmMenu')); } catch (_:Dynamic) {}
					if (ClientPrefs.data.flashing)
						FlxFlicker.flicker(_gainedText, 1, 0.03, true);
					if (_fpShake != null) { _fpShake.cancel(); _fpShake = null; }
					repositionAll();
					_timers.push(new FlxTimer().start(3 + (Math.abs(endFP) * 0.04), function(_) {
						if (_destroyed) return;
						_tweens.push(FlxTween.tween(_gainedText, {x: _gainedText.x, y: FlxG.height, alpha: 0}, 2, {
							ease: FlxEase.quartOut,
							onComplete: function(_) {
								_fpDone = true;
								checkFinish();
							}
						}));
					}));
					restoreMusic();
				}
			}, function(v:Float) {
				if (_destroyed) return;
				var cur:Int = Math.floor(v);
				if (swagFP == cur) return;
				swagFP = cur;
				_gainedText.text = '+ ${swagFP}FP';
				try
				{
					var snd = FlxG.sound.play(Paths.sound('scrollMenu'), 0.2);
					if (snd != null) snd.pitch = 1 + Math.abs(swagFP) * 0.01;
				}
				catch (_:Dynamic) {}
				if (_fpShake != null) _fpShake.cancel();
				_fpShake = FlxTween.shake(_gainedText, FlxMath.bound(swagFP * 0.002, 0, 0.05), 1);
				repositionAll();
			});
			_tweens.push(fpTw);
		}

		if (showRank)
		{
			var swagRank:Null<Int> = null;
			var endRank:Int = climbedRanks;
			var rkTw = FlxTween.num(0, endRank, 1 + (Math.abs(endRank) * 0.02), {
				startDelay: 1,
				ease: FlxEase.quadOut,
				onComplete: function(_) {
					if (_destroyed) return;
					_gainedRanksText.text = '+ ${endRank} RANK' + (endRank > 1 ? 'S' : '');
					repositionAll();
					if (!showFP)
						try { FlxG.sound.play(Paths.sound('confirmMenu')); } catch (_:Dynamic) {}
					if (ClientPrefs.data.flashing)
						FlxFlicker.flicker(_gainedRanksText, 1, 0.03, true);
					if (_rkShake != null) { _rkShake.cancel(); _rkShake = null; }
					repositionAll();
					_timers.push(new FlxTimer().start(3 + (Math.abs(endRank) * 0.03), function(_) {
						if (_destroyed) return;
						_tweens.push(FlxTween.tween(_gainedRanksText, {x: _gainedRanksText.x, y: FlxG.height, alpha: 0}, 2, {
							ease: FlxEase.quartOut,
							onComplete: function(_) {
								_rkDone = true;
								checkFinish();
							}
						}));
					}));
					restoreMusic();
				}
			}, function(v:Float) {
				if (_destroyed) return;
				var cur:Int = Math.floor(v);
				if (swagRank == cur) return;
				swagRank = cur;
				_gainedRanksText.text = '+ ${swagRank} RANK' + (swagRank > 1 ? 'S' : '');
				if (!showFP)
				{
					try
					{
						var snd = FlxG.sound.play(Paths.sound('scrollMenu'), 0.2);
						if (snd != null) snd.pitch = 1 + Math.abs(swagRank) * 0.01;
					}
					catch (_:Dynamic) {}
				}
				if (_rkShake != null) _rkShake.cancel();
				_rkShake = FlxTween.shake(_gainedRanksText, FlxMath.bound(swagRank * 0.002, 0, 0.05), 1);
				repositionAll();
			});
			_tweens.push(rkTw);
		}
	}

	override function destroy()
	{
		_destroyed = true;
		for (t in _timers)
			if (t != null) try { t.cancel(); } catch (_:Dynamic) {}
		_timers = [];
		if (_fpShake != null) { try { _fpShake.cancel(); } catch (_:Dynamic) {} _fpShake = null; }
		if (_rkShake != null) { try { _rkShake.cancel(); } catch (_:Dynamic) {} _rkShake = null; }
		for (tw in _tweens)
			if (tw != null) try { tw.cancel(); } catch (_:Dynamic) {}
		_tweens = [];
		if (_gainedText != null) FlxFlicker.stopFlickering(_gainedText);
		if (_gainedRanksText != null) FlxFlicker.stopFlickering(_gainedRanksText);
		super.destroy();
	}
}
