package online.substates;

import backend.Language;
import backend.ui.MiuixUI;
import backend.ui.MiuixUI.MiuixButton;
import backend.ui.MiuixUI.MiuixInputField;
import backend.ui.MiuixUI.MiuixSegmented;
import backend.ui.PsychUIInputText;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import objects.HealthIcon;
import online.OnlineManager;
import online.OnlineUiKit;

using StringTools;

class OnlineAuthSubState extends MusicBeatSubstate
{
	var _onClosed:Void->Void;
	var _camModal:FlxCamera;
	var _closing:Bool = false;
	var _isRegister:Bool = false;
	var _busy:Bool = false;

	var _guestGroup:FlxGroup;
	var _loggedGroup:FlxGroup;

	var _modeSeg:MiuixSegmented;
	var _userField:MiuixInputField;
	var _passField:MiuixInputField;
	var _passEyeBtn:MiuixButton;
	var _passEyeIcon:FlxSprite;
	var _confirmLbl:FlxText;
	var _confirmField:MiuixInputField;
	var _confirmEyeBtn:MiuixButton;
	var _confirmEyeIcon:FlxSprite;
	var _showPass:Bool = false;
	var _showConfirm:Bool = false;
	var _statusTxt:FlxText;
	var _submitBtn:MiuixButton;
	var _forgotBtn:MiuixButton;
	var _guestBtn:MiuixButton;
	var _guestTitleTxt:FlxText;
	var _guestSubTxt:FlxText;
	var _defaultAuthGroup:FlxGroup;
	var _dynamicFormGroup:FlxGroup;
	var _dynamicSwitchBtn:MiuixButton;
	var _useDynamicForm:Bool = false;
	var _dynInputs:Map<String, MiuixInputField> = new Map();
	var _dynFieldPages:Array<FlxGroup> = [];
	var _hasDynImages:Bool = false;
	var _dynPage:Int = 0;
	var _dynPagerGroup:FlxGroup;
	var _dynPageTxt:FlxText;
	var _dynCooldowns:Array<{btn:MiuixButton, baseLabel:String, left:Float, shown:Int}> = [];
	var _serverBtnsGroup:FlxGroup;
	var _drawerGroup:FlxGroup;
	var _drawerOpen:Bool = false;
	var _drawerPage:Int = 0;
	var _drawerItemsGroup:FlxGroup;
	var _drawerPageTxt:FlxText;
	var _prevOnServerInfoUpdated:Void->Void = null;
	static inline final DYN_FIELDS_PER_PAGE:Int = 3;
	static inline final DRAWER_BTNS_PER_PAGE:Int = 18;

	var _emailWarnBadge:FlxSprite;
	var _emailWarnTxt:FlxText;
	var _emailBtn:MiuixButton;

	var _loggedUserTxt:FlxText;
	var _loggedSkinTxt:FlxText;
	var _avatarStatusTxt:FlxText;
	var _photoRemoveBtn:MiuixButton;
	var _loggedIconGroup:FlxGroup;
	var _iconCenterX:Float = 0;
	var _iconCenterY:Float = 0;
	var _lastAvatarVer:Int = -1;
	var _statWinsTxt:FlxText;
	var _statMatchesTxt:FlxText;
	var _statRateTxt:FlxText;
	var _bioField:MiuixInputField;
	var _bioStatusTxt:FlxText;
	var _extGroup:FlxGroup;
	var _mx:Float = 0;
	var _my:Float = 0;
	var _mw:Int = 540;
	var _wasLoggedInOnOpen:Bool = false;

	var _prevOnAccountUpdated:Void->Void = null;
	var _prevOnAuthError:String->Void = null;
	var _prevOnExtUpdated:Void->Void = null;
	var _prevOnAvatarResult:Bool->String->String->Void = null;

	inline static function tr(key:String, def:String, ?vals:Array<Dynamic>):String
		return Language.getPhrase(key, def, vals);

	public function new(?onClosed:Void->Void)
	{
		super();
		_onClosed = onClosed;
	}

	override function create()
	{
		super.create();
		FlxG.mouse.visible = true;

		#if mobile
		if (touchPad != null)
		{
			touchPad.visible = false;
			touchPad.active = false;
		}
		#end

		_camModal = new FlxCamera();
		_camModal.bgColor.alpha = 0;
		FlxG.cameras.add(_camModal, false);

		var backdrop = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		backdrop.scale.set(FlxG.width, FlxG.height);
		backdrop.updateHitbox();
		backdrop.alpha = OnlineUiKit.isDarkMode ? 0.62 : 0.34;
		backdrop.scrollFactor.set();
		backdrop.cameras = [_camModal];
		add(backdrop);

		var mw = 540;
		var mh = 516;
		var mx:Float = Math.floor((FlxG.width - mw) * 0.5);
		var my:Float = Math.floor((FlxG.height - mh) * 0.5);
		var innerW:Int = mw - 56;
		_mx = mx;
		_my = my;
		_mw = mw;

		// Miuix SuperDialog floating window (24px squircle)
		add(OnlineUiKit.makeGlassPanel(mx, my, mw, mh, 0xD8121622, 24, 0x4EFFFFFF, 1.15, false, _camModal));

		var closeBtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + mw - 58, my + 16, 36, 36, 'X', function() finish(),
			OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 12, 14, _camModal), 12);

		_guestGroup = new FlxGroup();
		add(_guestGroup);

		_guestTitleTxt = MiuixUI.makeText(mx + 28, my + 18, innerW - 140, tr('online_account_title', 'Your Account'), 21, OnlineUiKit.TXT_PRIMARY, true, LEFT, _camModal);
		_guestGroup.add(_guestTitleTxt);
		_guestSubTxt = MiuixUI.makeText(mx + 28, my + 45, innerW - 140, tr('online_auth_sub', 'Sync your friends, match stats & custom profile'), 11, OnlineUiKit.TXT_MUTED, false, LEFT, _camModal);
		_guestGroup.add(_guestSubTxt);

		_defaultAuthGroup = new FlxGroup();
		_guestGroup.add(_defaultAuthGroup);

		_modeSeg = OnlineUiKit.themeSegmented(new MiuixSegmented(mx + 28, my + 82, innerW, 38, [
			tr('online_auth_signin', 'Sign In'),
			tr('online_auth_register', 'Create Account')
		], 0, function(idx)
		{
			_isRegister = (idx == 1);
			refreshAuthMode();
		}, 13, _camModal));
		_defaultAuthGroup.add(_modeSeg);

		_defaultAuthGroup.add(MiuixUI.makeText(mx + 28, my + 132, innerW, tr('online_auth_user_lbl', 'USERNAME'), 11, OnlineUiKit.TXT_MUTED, true, LEFT, _camModal));
		var initUser:String = (backend.ClientPrefs.data.onlineAuthUser != null && backend.ClientPrefs.data.onlineAuthUser.length > 0)
			? backend.ClientPrefs.data.onlineAuthUser
			: '';
		_userField = OnlineUiKit.themeInput(new MiuixInputField(mx + 28, my + 150, innerW, 40, initUser, tr('online_auth_user_ph', '3-20 characters'), 14, _camModal));
		_userField.maxLength = 20;
		_defaultAuthGroup.add(_userField);

		_defaultAuthGroup.add(MiuixUI.makeText(mx + 28, my + 202, innerW, tr('online_auth_pass_lbl', 'PASSWORD'), 11, OnlineUiKit.TXT_MUTED, true, LEFT, _camModal));
		_passField = OnlineUiKit.themeInput(new MiuixInputField(mx + 28, my + 220, innerW - 48, 40, '', tr('online_auth_pass_ph', 'At least 6 characters'), 14, _camModal));
		_passField.maxLength = 72;
		_passField.passwordMask = true;
		_passField.onSubmit = function() { if (!_isRegister) doSubmit(); };
		_defaultAuthGroup.add(_passField);

		_passEyeBtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + 28 + innerW - 42, my + 220, 42, 40, '', function()
		{
			_showPass = !_showPass;
			_passField.passwordMask = !_showPass;
			updateEyeIcon(_passEyeIcon, _showPass);
		}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 12, 12, _camModal), 12);
		_defaultAuthGroup.add(_passEyeBtn);

		_passEyeIcon = makeEyeIconSprite(mx + 28 + innerW - 42 + 9, my + 220 + 8, false);
		_defaultAuthGroup.add(_passEyeIcon);

		_confirmLbl = MiuixUI.makeText(mx + 28, my + 272, innerW, tr('online_auth_confirm_lbl', 'CONFIRM PASSWORD'), 11, OnlineUiKit.TXT_MUTED, true, LEFT, _camModal);
		_defaultAuthGroup.add(_confirmLbl);

		_confirmField = OnlineUiKit.themeInput(new MiuixInputField(mx + 28, my + 290, innerW - 48, 40, '', tr('online_auth_confirm_ph', 'Repeat password'), 14, _camModal));
		_confirmField.maxLength = 72;
		_confirmField.passwordMask = true;
		_confirmField.onSubmit = function() { if (_isRegister) doSubmit(); };
		_defaultAuthGroup.add(_confirmField);

		_confirmEyeBtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + 28 + innerW - 42, my + 290, 42, 40, '', function()
		{
			_showConfirm = !_showConfirm;
			_confirmField.passwordMask = !_showConfirm;
			updateEyeIcon(_confirmEyeIcon, _showConfirm);
		}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 12, 12, _camModal), 12);
		_defaultAuthGroup.add(_confirmEyeBtn);

		_confirmEyeIcon = makeEyeIconSprite(mx + 28 + innerW - 42 + 9, my + 290 + 8, false);
		_defaultAuthGroup.add(_confirmEyeIcon);

		_statusTxt = MiuixUI.makeText(mx + 28, my + 340, innerW, '', 12, OnlineUiKit.ACCENT_RED_TXT, true, CENTER, _camModal);
		_guestGroup.add(_statusTxt);

		_submitBtn = OnlineUiKit.styleMiuixPrimary(new MiuixButton(mx + 28, my + 372, innerW, 46, tr('online_auth_signin', 'Sign In'), doSubmit,
			OnlineUiKit.ACCENT_BLUE, OnlineUiKit.ACCENT_BLUE_HOVER, 0xFFFFFFFF, 14, 15, _camModal), 14);
		_guestGroup.add(_submitBtn);

		_guestBtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + 28, my + 432, innerW, 42, tr('online_auth_guest', 'Continue as Guest'), function() finish(),
			OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 14, 13, _camModal), 14);
		_guestGroup.add(_guestBtn);

		_forgotBtn = OnlineUiKit.styleMiuixTertiary(new MiuixButton(mx + 28 + innerW - 148, my + 200, 148, 20, tr('online_forgot_pass', 'Forgot password?'), function()
		{
			PsychUIInputText.focusOn = null;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.55);
			persistentUpdate = false;
			var preUser:String = (_userField != null && _userField.text != null) ? _userField.text.trim() : '';
			openSubState(new OnlineEmailRecoverySubState('reset', preUser));
		}, 0x00000000, 0x1AFFFFFF, 0xFF7CB8FF, 8, 10, _camModal), 8);
		_defaultAuthGroup.add(_forgotBtn);

		// Empty container populated dynamically ONLY when the connected server declares authForm JSON
		_dynamicFormGroup = new FlxGroup();
		_dynamicFormGroup.visible = false;
		_dynamicFormGroup.active = false;
		_guestGroup.add(_dynamicFormGroup);

		_dynamicSwitchBtn = OnlineUiKit.styleMiuixTertiary(new MiuixButton(mx + 28, my + 480, innerW, 24, '', function()
		{
			_useDynamicForm = !_useDynamicForm;
			setStatus('', OnlineUiKit.TXT_MUTED);
			refreshAuthMode();
		}, 0x00000000, 0x18FFFFFF, 0xFF7CB8FF, 8, 11, _camModal), 8);
		_dynamicSwitchBtn.visible = false;
		_dynamicSwitchBtn.active = false;
		_guestGroup.add(_dynamicSwitchBtn);

		_serverBtnsGroup = new FlxGroup();
		_guestGroup.add(_serverBtnsGroup);

		_drawerGroup = new FlxGroup();
		_drawerGroup.visible = false;
		_drawerGroup.active = false;
		_guestGroup.add(_drawerGroup);
		_drawerGroup.add(OnlineUiKit.makeGlassPanel(mx + 18, my + 66, mw - 36, mh - 84, 0xEA0F1422, 18, 0x55FFFFFF, 1.1, false, _camModal));
		_drawerGroup.add(MiuixUI.makeText(mx + 34, my + 78, 220, tr('online_server_actions', 'Server Actions'), 16, OnlineUiKit.TXT_PRIMARY, true, LEFT, _camModal));
		_drawerGroup.add(OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + mw - 104, my + 76, 70, 26, tr('online_close', 'Close'), function()
		{
			_drawerOpen = false;
			refreshDrawerVisibility();
		}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 9, 11, _camModal), 9));
		_drawerItemsGroup = new FlxGroup();
		_drawerGroup.add(_drawerItemsGroup);
		_drawerPageTxt = MiuixUI.makeText(mx + mw * 0.5 - 40, my + mh - 50, 80, '1 / 1', 11, OnlineUiKit.TXT_MUTED, true, CENTER, _camModal);
		_drawerGroup.add(_drawerPageTxt);
		_drawerGroup.add(OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + 34, my + mh - 56, 72, 26, '< Prev', function()
		{
			if (_drawerPage > 0) { _drawerPage--; rebuildDrawerPage(); }
		}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 9, 10, _camModal), 9));
		_drawerGroup.add(OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + mw - 106, my + mh - 56, 72, 26, 'Next >', function()
		{
			var info = online.OnlineServerInfo.current;
			var total = (info != null && info.customButtons != null) ? info.customButtons.length : 0;
			var maxPages = Std.int(Math.ceil(total / DRAWER_BTNS_PER_PAGE));
			if (_drawerPage + 1 < maxPages) { _drawerPage++; rebuildDrawerPage(); }
		}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 9, 10, _camModal), 9));

		// logged-in view (Miuix neutral hierarchy, zero dark-blue hero block)
		_loggedGroup = new FlxGroup();
		add(_loggedGroup);

		_loggedGroup.add(OnlineUiKit.makeDivider(mx + 28, my + 232, innerW, OnlineUiKit.BORDER_SUBTLE, _camModal));
		_loggedGroup.add(MiuixUI.makeText(mx + 28, my + 18, 210, tr('online_your_account_hdr', 'Your Account'), 20, OnlineUiKit.TXT_PRIMARY, true, LEFT, _camModal));

		_extGroup = new FlxGroup();
		_loggedGroup.add(_extGroup);

		// avatar well + username + equipped skin + photo controls
		var avX:Float = mx + 28;
		var avY:Float = my + 60;
		var avS = 66;
		_iconCenterX = avX + avS * 0.5;
		_iconCenterY = avY + avS * 0.5;
		_loggedIconGroup = new FlxGroup();
		_loggedGroup.add(_loggedIconGroup);

		_loggedUserTxt = MiuixUI.makeText(avX + avS + 16, avY + 2, innerW - avS - 134, '', 21, OnlineUiKit.TXT_PRIMARY, true, LEFT, _camModal);
		_loggedGroup.add(_loggedUserTxt);
		_loggedSkinTxt = MiuixUI.makeText(avX + avS + 16, avY + 30, innerW - avS - 134, '', 11, OnlineUiKit.ACCENT_BLUE_TXT, false, LEFT, _camModal);
		_loggedGroup.add(_loggedSkinTxt);
		_avatarStatusTxt = MiuixUI.makeText(avX + avS + 16, avY + 48, innerW - avS - 20, '', 10, OnlineUiKit.ACCENT_AMBER_TXT, true, LEFT, _camModal);
		_loggedGroup.add(_avatarStatusTxt);

		var photoBtn = OnlineUiKit.styleMiuixTertiary(new MiuixButton(mx + mw - 28 - 88, avY + 6, 88, 28, tr('online_photo_btn', 'Photo'), function()
		{
			PsychUIInputText.focusOn = null;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.55);
			online.OnlineAvatarManager.pickAndUploadAvatar(function(ok:Bool, msg:String)
			{
				if (!exists || !alive || _closing) return;
				if (_avatarStatusTxt != null)
				{
					_avatarStatusTxt.text = msg != null ? msg : '';
					_avatarStatusTxt.color = ok ? OnlineUiKit.ACCENT_BLUE_TXT : OnlineUiKit.ACCENT_RED_TXT;
				}
				rebuildEquippedAvatar();
			});
		}, OnlineUiKit.ACCENT_BLUE_BG, OnlineUiKit.ACCENT_BLUE_BG, OnlineUiKit.ACCENT_BLUE_TXT, 10, 11, _camModal), 10);
		_loggedGroup.add(photoBtn);

		_photoRemoveBtn = OnlineUiKit.styleMiuixDangerSoft(new MiuixButton(mx + mw - 28 - 88, avY + 38, 88, 24, tr('online_photo_remove', 'Remove'), function()
		{
			PsychUIInputText.focusOn = null;
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.5);
			online.OnlineAvatarManager.clearLocalPreview();
			OnlineManager.removeAvatar();
		}, OnlineUiKit.ACCENT_RED_BG, OnlineUiKit.ACCENT_RED_BG, OnlineUiKit.ACCENT_RED_TXT, 9, 10, _camModal), 9);
		_photoRemoveBtn.visible = false;
		_photoRemoveBtn.active = false;
		_loggedGroup.add(_photoRemoveBtn);

		// 3 stat tiles: WINS | MATCHES | WIN RATE
		var stGap = 12;
		var stW = Std.int((innerW - stGap * 2) / 3);
		var stY:Float = my + 144;
		var stH = 70;
		for (i in 0...3)
		{
			var sx:Float = mx + 28 + i * (stW + stGap);
			_loggedGroup.add(OnlineUiKit.makeGlassPanel(sx, stY, stW, stH, 0x1EFFFFFF, 16, 0x2CFFFFFF, 1.0, false, _camModal));
		}
		_statWinsTxt = MiuixUI.makeText(mx + 28, stY + 12, stW, '0', 22, OnlineUiKit.ACCENT_GREEN, true, CENTER, _camModal);
		_loggedGroup.add(_statWinsTxt);
		_loggedGroup.add(MiuixUI.makeText(mx + 28, stY + 44, stW, tr('online_stat_wins', 'WINS'), 10, OnlineUiKit.TXT_MUTED, true, CENTER, _camModal));

		var sx2:Float = mx + 28 + stW + stGap;
		_statMatchesTxt = MiuixUI.makeText(sx2, stY + 12, stW, '0', 22, OnlineUiKit.ACCENT_BLUE, true, CENTER, _camModal);
		_loggedGroup.add(_statMatchesTxt);
		_loggedGroup.add(MiuixUI.makeText(sx2, stY + 44, stW, tr('online_stat_matches', 'MATCHES'), 10, OnlineUiKit.TXT_MUTED, true, CENTER, _camModal));

		var sx3:Float = mx + 28 + (stW + stGap) * 2;
		_statRateTxt = MiuixUI.makeText(sx3, stY + 12, stW, '--', 22, OnlineUiKit.ACCENT_AMBER, true, CENTER, _camModal);
		_loggedGroup.add(_statRateTxt);
		_loggedGroup.add(MiuixUI.makeText(sx3, stY + 44, stW, tr('online_stat_winrate', 'WIN RATE'), 10, OnlineUiKit.TXT_MUTED, true, CENTER, _camModal));

		// ABOUT ME section
		_loggedGroup.add(MiuixUI.makeText(mx + 28, my + 248, 220, tr('online_about_me_lbl', 'ABOUT ME'), 11, OnlineUiKit.TXT_MUTED, true, LEFT, _camModal));
		_bioStatusTxt = MiuixUI.makeText(mx + 28 + 200, my + 248, innerW - 200, '', 11, OnlineUiKit.ACCENT_GREEN_TXT, true, RIGHT, _camModal);
		_loggedGroup.add(_bioStatusTxt);

		_bioField = OnlineUiKit.themeInput(new MiuixInputField(mx + 28, my + 268, innerW - 104, 42, '', tr('online_bio_ph', 'Write something about yourself...'), 13, _camModal));
		_bioField.maxLength = 200;
		_bioField.onSubmit = saveBio;
		_loggedGroup.add(_bioField);

		var saveBioBtn = OnlineUiKit.styleMiuixPrimary(new MiuixButton(mx + 28 + innerW - 94, my + 268, 94, 42, tr('online_save_btn', 'Save'), saveBio,
			OnlineUiKit.ACCENT_BLUE, OnlineUiKit.ACCENT_BLUE_HOVER, 0xFFFFFFFF, 14, 13, _camModal), 14);
		_loggedGroup.add(saveBioBtn);

		// three compact action buttons: Change Password | Recovery Email | Report a Bug
		var thirdGap = 10;
		var thirdW = Std.int((innerW - thirdGap * 2) / 3);
		var actY:Float = my + 332;
		var passBtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + 28, actY, thirdW, 54, tr('online_change_pass_short', 'Password'), function()
		{
			PsychUIInputText.focusOn = null;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			persistentUpdate = false;
			openSubState(new OnlineChangePasswordSubState());
		}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 14, 12, _camModal), 14);
		_loggedGroup.add(passBtn);

		_emailBtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + 28 + thirdW + thirdGap, actY, thirdW, 54, tr('online_email_btn_add', '! Add Email'), function()
		{
			PsychUIInputText.focusOn = null;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			persistentUpdate = false;
			openSubState(new OnlineEmailRecoverySubState('bind'));
		}, 0x3DF59E0B, 0x5CF59E0B, 0xFFFDE68A, 14, 12, _camModal), 14);
		_loggedGroup.add(_emailBtn);

		var bugBtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(mx + 28 + (thirdW + thirdGap) * 2, actY, innerW - (thirdW + thirdGap) * 2, 54, tr('online_report_bug_btn', 'Report a Bug'), function()
		{
			PsychUIInputText.focusOn = null;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			persistentUpdate = false;
			openSubState(new OnlineReportSubState('bug'));
		}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 14, 12, _camModal), 14);
		_loggedGroup.add(bugBtn);

		// warning badge next to "Your Account" when account has no recovery email linked
		_emailWarnBadge = makeWarnTriangleBadge(mx + 28 + 162, my + 20, 22);
		_loggedGroup.add(_emailWarnBadge);
		_emailWarnTxt = MiuixUI.makeText(mx + 28 + 188, my + 23, 120, 'No email', 11, 0xFFFBBF24, true, LEFT, _camModal);
		_loggedGroup.add(_emailWarnTxt);

		_loggedGroup.add(OnlineUiKit.makeDivider(mx + 28, my + mh - 74, innerW, OnlineUiKit.BORDER_SUBTLE, _camModal));

		_loggedGroup.add(MiuixUI.makeText(mx + 28, my + mh - 49, innerW - 140, tr('online_signed_in_footer', 'Signed in on Uli Online'), 12, OnlineUiKit.TXT_MUTED, false, LEFT, _camModal));

		var logoutBtn = OnlineUiKit.styleMiuixDangerSoft(new MiuixButton(mx + mw - 28 - 120, my + mh - 58, 120, 38, tr('online_auth_logout', 'Log Out'), function()
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
			_wasLoggedInOnOpen = false;
			OnlineManager.logoutAccount();
			refreshView();
		}, OnlineUiKit.ACCENT_RED_BG, OnlineUiKit.ACCENT_RED_BG, OnlineUiKit.ACCENT_RED_TXT, 12, 13, _camModal), 12);
		_loggedGroup.add(logoutBtn);

		add(closeBtn);

		_wasLoggedInOnOpen = OnlineManager.isLoggedIn();
		_prevOnAccountUpdated = OnlineManager.onAccountUpdated;
		_prevOnAuthError = OnlineManager.onAuthError;
		_prevOnExtUpdated = online.OnlineServerExt.setOnExtUpdated(function()
		{
			if (!exists || !alive || _closing) return;
			rebuildExtControls();
		});
		_prevOnServerInfoUpdated = online.OnlineServerInfo.onUpdated;
		online.OnlineServerInfo.onUpdated = function()
		{
			if (_prevOnServerInfoUpdated != null) _prevOnServerInfoUpdated();
			if (!exists || !alive || _closing) return;
			syncServerInfoMode();
		};
		syncServerInfoMode();
		if (!OnlineManager.isLanMode)
			online.OnlineServerInfo.fetchAsync(OnlineManager.getConnectedHttpBaseUrl());
		_prevOnAvatarResult = OnlineManager.onAvatarResult;
		OnlineManager.onAvatarResult = function(ok:Bool, status:String, msg:String)
		{
			if (_prevOnAvatarResult != null) _prevOnAvatarResult(ok, status, msg);
			if (!exists || !alive || _closing) return;
			if (_avatarStatusTxt != null)
			{
				_avatarStatusTxt.text = msg != null ? msg : '';
				_avatarStatusTxt.color = ok ? (status == 'pending' ? 0xFFFBBF24 : OnlineUiKit.ACCENT_GREEN_TXT) : OnlineUiKit.ACCENT_RED_TXT;
			}
			refreshView();
		};
		OnlineManager.onAccountUpdated = function()
		{
			if (_prevOnAccountUpdated != null) _prevOnAccountUpdated();
			if (!exists || !alive || _closing) return;
			_busy = false;
			if (OnlineManager.isLoggedIn())
			{
				if (_wasLoggedInOnOpen)
				{
					refreshView();
					if (_bioStatusTxt != null)
					{
						_bioStatusTxt.text = tr('online_bio_saved', 'Profile description saved!');
						_bioStatusTxt.color = OnlineUiKit.ACCENT_GREEN_TXT;
					}
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.55);
				}
				else
				{
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.65);
					finish();
				}
			}
			else
			{
				_wasLoggedInOnOpen = false;
				refreshView();
			}
		};
		OnlineManager.onAuthError = function(err:String)
		{
			if (!exists || !alive || _closing) return;
			_busy = false;
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.55);
			setStatus(err != null ? err : tr('online_auth_err_generic', 'Authentication error.'), OnlineUiKit.ACCENT_RED_TXT);
			refreshAuthMode();
		};

		refreshView();
	}

	function makeWarnTriangleBadge(x:Float, y:Float, size:Int):FlxSprite
	{
		var spr = new FlxSprite(x, y);
		var sh = new openfl.display.Shape();
		var g = sh.graphics;
		g.lineStyle(1.8, 0xFFFDE68A, 0.95);
		g.beginFill(0xFFF59E0B, 0.92);
		g.moveTo(size * 0.5, 2);
		g.lineTo(size - 2, size - 2);
		g.lineTo(2, size - 2);
		g.lineTo(size * 0.5, 2);
		g.endFill();
		g.lineStyle(2.0, 0xFF1A1200, 1.0);
		g.moveTo(size * 0.5, size * 0.34);
		g.lineTo(size * 0.5, size * 0.64);
		g.lineStyle(0, 0, 0);
		g.beginFill(0xFF1A1200, 1.0);
		g.drawCircle(size * 0.5, size * 0.78, 1.35);
		g.endFill();
		var bmp = new openfl.display.BitmapData(size, size, true, 0);
		bmp.draw(sh, null, null, null, null, true);
		spr.loadGraphic(bmp);
		spr.antialiasing = true;
		spr.scrollFactor.set();
		spr.cameras = [_camModal];
		return spr;
	}

	function makeEyeIconSprite(x:Float, y:Float, shown:Bool):FlxSprite
	{
		var spr = new FlxSprite(x, y);
		spr.scrollFactor.set();
		spr.cameras = [_camModal];
		updateEyeIcon(spr, shown);
		return spr;
	}

	function updateEyeIcon(spr:FlxSprite, shown:Bool)
	{
		if (spr == null) return;
		var size = 24;
		var sh = new openfl.display.Shape();
		var g = sh.graphics;
		var col:Int = shown ? 0xFF7CE8FF : 0xFFC2CEEA;

		// eye outer contour
		g.lineStyle(2.2, col, 1.0);
		g.moveTo(2, 12);
		g.curveTo(12, 3, 22, 12);
		g.curveTo(12, 21, 2, 12);

		// pupil
		g.lineStyle(0, 0, 0);
		g.beginFill(col, 1.0);
		g.drawCircle(12, 12, 3.2);
		g.endFill();

		// slash when masked
		if (!shown)
		{
			g.lineStyle(2.4, 0xFFFF6E76, 1.0);
			g.moveTo(4, 20);
			g.lineTo(20, 4);
		}

		var bmp = new openfl.display.BitmapData(size, size, true, 0);
		bmp.draw(sh);
		spr.loadGraphic(bmp);
		spr.antialiasing = true;
	}

	function setStatus(msg:String, col:Int)
	{
		if (_statusTxt != null)
		{
			_statusTxt.text = msg;
			_statusTxt.color = col;
		}
	}

	function rebuildEquippedAvatar()
	{
		if (_loggedIconGroup == null) return;
		_loggedIconGroup.clear();
		_lastAvatarVer = online.OnlineAvatarManager.version;

		var acc = OnlineManager.account;
		var accUser:String = (acc != null && acc.username != null) ? acc.username : '';
		var appHash:String = (acc != null && acc.avatarHash != null) ? acc.avatarHash : '';
		var pendHash:String = (acc != null && acc.avatarPendingHash != null) ? acc.avatarPendingHash : '';
		var hasAnyPhoto = (appHash.length > 0 || pendHash.length > 0);
		if (_photoRemoveBtn != null)
		{
			_photoRemoveBtn.visible = hasAnyPhoto;
			_photoRemoveBtn.active = hasAnyPhoto;
		}
		if (_avatarStatusTxt != null && acc != null)
		{
			if (pendHash.length > 0)
			{
				_avatarStatusTxt.text = tr('online_avatar_pending', 'Photo pending admin approval');
				_avatarStatusTxt.color = 0xFFFBBF24;
			}
			else if (acc.avatarRejectReason != null && acc.avatarRejectReason.length > 0)
			{
				_avatarStatusTxt.text = tr('online_avatar_rejected', 'Rejected: {1}', [acc.avatarRejectReason]);
				_avatarStatusTxt.color = OnlineUiKit.ACCENT_RED_TXT;
			}
			else if (appHash.length > 0 && (_avatarStatusTxt.text == null || _avatarStatusTxt.text.length == 0))
			{
				_avatarStatusTxt.text = '';
			}
		}

		var photoBmp = online.OnlineAvatarManager.getLocalPreview(accUser);
		var cacheTag = 'local_' + accUser + '_' + _lastAvatarVer;
		var borderCol:Int = (pendHash.length > 0) ? 0xFFF59E0B : 0xFF38BDF8;
		if (photoBmp == null && pendHash.length > 0)
		{
			photoBmp = online.OnlineAvatarManager.getBitmap(accUser, pendHash, true);
			cacheTag = 'p_' + accUser + '_' + pendHash;
		}
		if (photoBmp == null && appHash.length > 0)
		{
			photoBmp = online.OnlineAvatarManager.getBitmap(accUser, appHash, false);
			cacheTag = 'a_' + accUser + '_' + appHash;
			borderCol = 0xFF38BDF8;
		}
		var avX:Float = _mx + 28;
		var innerW:Int = _mw - 56;
		var avS = 66;
		if (photoBmp != null)
		{
			_loggedIconGroup.add(online.OnlineAvatarManager.makeSquirclePhotoSprite(_iconCenterX, _iconCenterY, 70, photoBmp, cacheTag, borderCol, OnlineUiKit.BG_INSET, _camModal));
			if (_loggedUserTxt != null) { _loggedUserTxt.x = avX + avS + 16; _loggedUserTxt.fieldWidth = innerW - avS - 134; }
			if (_loggedSkinTxt != null) { _loggedSkinTxt.x = avX + avS + 16; _loggedSkinTxt.fieldWidth = innerW - avS - 134; }
			if (_avatarStatusTxt != null) { _avatarStatusTxt.x = avX + avS + 16; _avatarStatusTxt.fieldWidth = innerW - avS - 110; }
			return;
		}

		// no profile photo: omit default character icon and align account text flush-left
		if (_loggedUserTxt != null) { _loggedUserTxt.x = avX; _loggedUserTxt.fieldWidth = innerW - 110; }
		if (_loggedSkinTxt != null) { _loggedSkinTxt.x = avX; _loggedSkinTxt.fieldWidth = innerW - 110; }
		if (_avatarStatusTxt != null) { _avatarStatusTxt.x = avX; _avatarStatusTxt.fieldWidth = innerW - 110; }
	}

	function refreshView()
	{
		var logged:Bool = OnlineManager.isLoggedIn();
		_guestGroup.visible = !logged;
		_guestGroup.active = !logged;
		_loggedGroup.visible = logged;
		_loggedGroup.active = logged;
		if (logged && OnlineManager.account != null)
		{
			var wins:Int = OnlineManager.account.wins;
			var matches:Int = OnlineManager.account.matches;
			var rateStr:String = (matches > 0) ? (Math.round((wins * 100.0) / matches) + '%') : '--';
			var sk = OnlineManager.getSkin().trim();
			_loggedUserTxt.text = '@' + OnlineManager.account.username;
			if (_loggedSkinTxt != null)
				_loggedSkinTxt.text = sk.length > 0 ? tr('online_equipped_skin_inline', 'Equipped Skin: {1}', [sk]) : tr('online_equipped_skin_auto', 'Equipped Skin: Song Default');
			if (_statWinsTxt != null) _statWinsTxt.text = Std.string(wins);
			if (_statMatchesTxt != null) _statMatchesTxt.text = Std.string(matches);
			if (_statRateTxt != null) _statRateTxt.text = rateStr;
			var hasEm:Bool = (OnlineManager.account.hasEmail == true);
			if (_emailWarnBadge != null) _emailWarnBadge.visible = !hasEm;
			if (_emailWarnTxt != null) _emailWarnTxt.visible = !hasEm;
			if (_emailBtn != null)
			{
				_emailBtn.setText(hasEm ? tr('online_email_btn_set', 'Email Linked') : tr('online_email_btn_add', '! Add Email'));
				_emailBtn.setColors(
					hasEm ? OnlineUiKit.BTN_SECONDARY : 0x3DF59E0B,
					hasEm ? OnlineUiKit.BTN_SECONDARY_HOVER : 0x5CF59E0B,
					hasEm ? OnlineUiKit.ACCENT_GREEN_TXT : 0xFFFDE68A
				);
			}
			rebuildEquippedAvatar();
			if (_bioField != null)
			{
				var b = OnlineManager.account.bio != null ? OnlineManager.account.bio : '';
				if (PsychUIInputText.focusOn != _bioField.input)
					_bioField.text = b;
			}
		}
		else
		{
			refreshAuthMode();
		}
		rebuildExtControls();
	}

	function rebuildExtControls()
	{
		if (_extGroup == null) return;
		_extGroup.clear();
		if (!OnlineManager.isLoggedIn()) return;
		online.OnlineServerExt.attachAuthHeaderControls(
			openSubState,
			function() persistentUpdate = false,
			_extGroup, _mx, _mw, _my, _camModal
		);
	}

	function saveBio()
	{
		if (!OnlineManager.isLoggedIn() || _bioField == null) return;
		PsychUIInputText.focusOn = null;
		var txt:String = _bioField.text != null ? _bioField.text.trim() : '';
		OnlineManager.updateBio(txt);
		if (_bioStatusTxt != null)
		{
			_bioStatusTxt.text = tr('online_sending', 'Saving...');
			_bioStatusTxt.color = OnlineUiKit.ACCENT_CYAN;
		}
	}

	override function closeSubState()
	{
		persistentUpdate = true;
		super.closeSubState();
	}

	function syncServerInfoMode()
	{
		var info = online.OnlineServerInfo.current;
		var form = (info != null) ? info.authForm : null;
		_useDynamicForm = (form != null && form.replaceDefault);
		_dynPage = 0;
		_drawerOpen = false;
		_drawerPage = 0;

		if (_guestTitleTxt != null)
			_guestTitleTxt.text = (form != null && form.title != null && form.title.length > 0)
				? form.title
				: tr('online_account_title', 'Your Account');
		if (_guestSubTxt != null)
			_guestSubTxt.text = (form != null && form.subtitle != null && form.subtitle.length > 0)
				? form.subtitle
				: tr('online_auth_sub', 'Sync your friends, match stats & custom profile');

		if (_submitBtn != null)
		{
			var accent = (info != null) ? online.OnlineServerInfo.parseAccentColor(info.accentHex) : null;
			if (accent != null)
			{
				var r = Math.min(255, ((accent >> 16) & 0xFF) + 28);
				var g = Math.min(255, ((accent >> 8) & 0xFF) + 28);
				var b = Math.min(255, (accent & 0xFF) + 28);
				var hov = (0xFF << 24) | (Std.int(r) << 16) | (Std.int(g) << 8) | Std.int(b);
				_submitBtn.setColors(accent, hov, 0xFFFFFFFF);
			}
			else
			{
				_submitBtn.setColors(OnlineUiKit.ACCENT_BLUE, OnlineUiKit.ACCENT_BLUE_HOVER, 0xFFFFFFFF);
			}
		}

		rebuildDynamicForm(form);
		rebuildServerCustomButtons();
		refreshDrawerVisibility();
		refreshAuthMode();
	}

	function collectDynamicFormPayload():Dynamic
	{
		var payload:Dynamic = {};
		for (k => inp in _dynInputs)
		{
			if (inp != null && inp.text != null)
				Reflect.setField(payload, k, inp.passwordMask ? inp.text : inp.text.trim());
		}
		return payload;
	}

	function runCustomButton(cb:online.OnlineServerInfo.ServerCustomButton)
	{
		if (cb.action == 'postEndpoint')
		{
			if (_busy) return;
			_busy = true;
			_busyElapsed = 0;
			setStatus(tr('online_sending', 'Sending...'), OnlineUiKit.ACCENT_CYAN);
			online.OnlineServerInfo.executeButton(cb, null, collectDynamicFormPayload(), function(ok:Bool, msg:String, res:Dynamic) {
				if (!exists || !alive || _closing) return;
				_busy = false;
				var tok = (res != null && res.token != null) ? Std.string(res.token).trim() : '';
				if (ok && tok.length > 0)
				{
					OnlineManager.applyExternalAuthToken(tok, res.account);
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.65);
					finish();
					return;
				}
				setStatus(msg != null && msg.length > 0 ? msg : (ok ? 'Done.' : 'Request failed.'), ok ? OnlineUiKit.ACCENT_GREEN_TXT : OnlineUiKit.ACCENT_RED_TXT);
				FlxG.sound.play(Paths.sound(ok ? 'confirmMenu' : 'cancelMenu'), 0.55);
				refreshAuthMode();
			});
			return;
		}
		online.OnlineServerInfo.executeButton(cb, function(msg:String) {
			if (!exists || !alive || _closing) return;
			setStatus(msg, OnlineUiKit.ACCENT_CYAN);
			if (_drawerOpen) { _drawerOpen = false; refreshDrawerVisibility(); }
		}, null, null, openSubState);
	}

	static function clearAndDestroyGroup(g:FlxGroup):Void
	{
		if (g == null) return;
		if (g.members != null)
		{
			for (m in g.members)
				if (m != null) try { m.destroy(); } catch (_:Dynamic) {}
		}
		g.clear();
	}

	function rebuildDynamicForm(form:Null<online.OnlineServerInfo.ServerAuthForm>, preserveText:Bool = false)
	{
		if (_dynamicFormGroup == null) return;
		var savedText:Map<String, String> = new Map();
		if (preserveText)
		{
			for (k => prevInp in _dynInputs)
				if (prevInp != null && prevInp.text != null) savedText.set(k, prevInp.text);
		}
		clearAndDestroyGroup(_dynamicFormGroup);
		_dynInputs.clear();
		_dynFieldPages = [];
		_dynCooldowns = [];
		_dynPagerGroup = null;
		_dynPageTxt = null;
		_hasDynImages = false;
		if (form == null || form.fields == null || form.fields.length == 0) return;

		var innerW:Int = _mw - 56;
		var totalPages:Int = Std.int(Math.ceil(form.fields.length / DYN_FIELDS_PER_PAGE));
		for (p in 0...totalPages)
		{
			var pg = new FlxGroup();
			_dynFieldPages.push(pg);
			_dynamicFormGroup.add(pg);
		}

		for (idx in 0...form.fields.length)
		{
			var f = form.fields[idx];
			var pageIdx = Std.int(Math.floor(idx / DYN_FIELDS_PER_PAGE));
			var rowIdx = idx % DYN_FIELDS_PER_PAGE;
			var pg = _dynFieldPages[pageIdx];
			var curY:Float = _my + 86 + rowIdx * 70;

			pg.add(MiuixUI.makeText(_mx + 28, curY, innerW, f.label.toUpperCase(), 11, OnlineUiKit.TXT_MUTED, true, LEFT, _camModal));
			var imgPad:Float = 0;
			var fImgUrl = (f.imageUrl != null) ? f.imageUrl.trim() : '';
			var fImgHash = (f.imageHash != null) ? f.imageHash.trim() : '';
			if (fImgUrl.length > 0 && fImgHash.length > 0)
			{
				_hasDynImages = true;
				var fBmp = online.OnlineAvatarManager.getCustomUrlBitmap('authf_' + f.id, fImgUrl, fImgHash);
				if (fBmp != null)
					pg.add(online.OnlineAvatarManager.makeSquirclePhotoSprite(_mx + 48, curY + 38, 38, fBmp, 'authf_' + f.id + '_' + fImgHash, OnlineUiKit.ACCENT_CYAN, OnlineUiKit.BG_INSET, _camModal));
				else
					pg.add(online.OnlineAvatarManager.makeSquircleFrame(_mx + 48, curY + 38, 38, OnlineUiKit.ACCENT_CYAN, OnlineUiKit.BG_INSET, _camModal));
				imgPad = 48;
			}
			var hasAct = (f.action != null);
			var actW:Int = hasAct ? 110 : 0;
			var inpW:Int = Std.int(Math.max(80, innerW - imgPad - (hasAct ? (actW + 8) : 0)));
			var initVal = savedText.exists(f.id) ? savedText.get(f.id) : '';
			var inp = OnlineUiKit.themeInput(new MiuixInputField(_mx + 28 + imgPad, curY + 18, inpW, 40, initVal, f.placeholder != null ? f.placeholder : '', 14, _camModal));
			inp.maxLength = (f.maxLength != null && f.maxLength > 0) ? f.maxLength : 96;
			inp.passwordMask = (f.masked == true);
			inp.onSubmit = function() { if (_useDynamicForm) doSubmit(); };
			pg.add(inp);
			_dynInputs.set(f.id, inp);

			if (hasAct)
			{
				var fa = f.action;
				var cdEntry = {btn: null, baseLabel: fa.label, left: 0.0, shown: -1};
				var abtn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(_mx + 28 + imgPad + inpW + 8, curY + 18, actW, 40, fa.label, function()
				{
					if (_busy || cdEntry.left > 0) return;
					var payload:Dynamic = {};
					if (fa.sendFields != null && fa.sendFields.length > 0)
					{
						for (sf in fa.sendFields)
						{
							var src = _dynInputs.get(sf);
							Reflect.setField(payload, sf, (src != null && src.text != null) ? src.text.trim() : '');
						}
					}
					else
					{
						Reflect.setField(payload, f.id, (inp.text != null) ? inp.text.trim() : '');
					}
					_busy = true;
					_busyElapsed = 0;
					setStatus(tr('online_sending', 'Sending...'), OnlineUiKit.ACCENT_CYAN);
					online.OnlineServerInfo.postFormEndpointAsync(OnlineManager.getConnectedHttpBaseUrl(), fa.endpoint, payload, function(ok:Bool, msg:String, _res:Dynamic) {
						if (!exists || !alive || _closing) return;
						_busy = false;
						if (ok && fa.cooldownSec != null && fa.cooldownSec > 0)
						{
							cdEntry.left = fa.cooldownSec;
							cdEntry.shown = -1;
						}
						setStatus(msg != null && msg.length > 0 ? msg : (ok ? 'Sent.' : 'Request failed.'), ok ? OnlineUiKit.ACCENT_GREEN_TXT : OnlineUiKit.ACCENT_RED_TXT);
						FlxG.sound.play(Paths.sound(ok ? 'confirmMenu' : 'cancelMenu'), 0.55);
						refreshAuthMode();
					});
				}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 12, 12, _camModal), 12);
				cdEntry.btn = abtn;
				_dynCooldowns.push(cdEntry);
				pg.add(abtn);
			}
		}

		if (totalPages > 1)
		{
			_dynPagerGroup = new FlxGroup();
			_dynPagerGroup.add(OnlineUiKit.styleMiuixSecondary(new MiuixButton(_mx + 28, _my + 302, 74, 24, '< Prev', function()
			{
				if (_dynPage > 0) { _dynPage--; refreshDynFieldPages(); }
			}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 8, 10, _camModal), 8));
			_dynPageTxt = MiuixUI.makeText(_mx + 102, _my + 306, innerW - 148, '1 / ' + totalPages, 11, OnlineUiKit.TXT_MUTED, true, CENTER, _camModal);
			_dynPagerGroup.add(_dynPageTxt);
			_dynPagerGroup.add(OnlineUiKit.styleMiuixSecondary(new MiuixButton(_mx + _mw - 28 - 74, _my + 302, 74, 24, 'Next >', function()
			{
				if (_dynPage + 1 < _dynFieldPages.length) { _dynPage++; refreshDynFieldPages(); }
			}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 8, 10, _camModal), 8));
			_dynamicFormGroup.add(_dynPagerGroup);
		}
		refreshDynFieldPages();
	}

	function refreshDynFieldPages()
	{
		for (i in 0..._dynFieldPages.length)
		{
			var pg = _dynFieldPages[i];
			var show = (i == _dynPage);
			pg.visible = show;
			pg.active = show;
		}
		if (_dynPageTxt != null)
			_dynPageTxt.text = (_dynPage + 1) + ' / ' + _dynFieldPages.length;
	}

	function rebuildServerCustomButtons()
	{
		if (_serverBtnsGroup == null) return;
		clearAndDestroyGroup(_serverBtnsGroup);
		var info = online.OnlineServerInfo.current;
		if (info == null || info.customButtons == null || info.customButtons.length == 0) return;
		var btns = info.customButtons;
		if (btns.length <= 3)
		{
			var gap:Int = 6;
			var bw:Int = 74;
			var totalW:Int = bw * btns.length + gap * (btns.length - 1);
			var startX:Float = _mx + _mw - 64 - totalW;
			for (i in 0...btns.length)
			{
				var cb = btns[i];
				var btn = OnlineUiKit.styleMiuixTertiary(new MiuixButton(startX + i * (bw + gap), _my + 22, bw, 26, cb.label, function()
				{
					runCustomButton(cb);
				}, 0x1AFFFFFF, 0x2EFFFFFF, 0xFFE2E8F0, 8, 10, _camModal), 8);
				_serverBtnsGroup.add(btn);
			}
		}
		else
		{
			var drawerBtn = OnlineUiKit.styleMiuixTertiary(new MiuixButton(_mx + _mw - 64 - 116, _my + 22, 116, 26, 'Actions (' + btns.length + ')', function()
			{
				_drawerOpen = !_drawerOpen;
				rebuildDrawerPage();
				refreshDrawerVisibility();
			}, 0x26FFFFFF, 0x3DFFFFFF, 0xFFFFFFFF, 8, 10, _camModal), 8);
			_serverBtnsGroup.add(drawerBtn);
			rebuildDrawerPage();
		}
	}

	function rebuildDrawerPage()
	{
		if (_drawerItemsGroup == null) return;
		clearAndDestroyGroup(_drawerItemsGroup);
		var info = online.OnlineServerInfo.current;
		if (info == null || info.customButtons == null || info.customButtons.length == 0) return;
		var btns = info.customButtons;
		var maxPages:Int = Std.int(Math.ceil(btns.length / DRAWER_BTNS_PER_PAGE));
		if (_drawerPage >= maxPages) _drawerPage = maxPages - 1;
		if (_drawerPage < 0) _drawerPage = 0;

		var startIdx = _drawerPage * DRAWER_BTNS_PER_PAGE;
		var endIdx = Std.int(Math.min(btns.length, startIdx + DRAWER_BTNS_PER_PAGE));
		var cols:Int = 3;
		var gapX:Int = 10;
		var gapY:Int = 10;
		var areaW:Int = _mw - 68;
		var bw:Int = Std.int((areaW - gapX * (cols - 1)) / cols);
		var bh:Int = 44;
		var baseX:Float = _mx + 34;
		var baseY:Float = _my + 118;

		for (i in startIdx...endIdx)
		{
			var slot = i - startIdx;
			var col = slot % cols;
			var row = Std.int(Math.floor(slot / cols));
			var cb = btns[i];
			var btn = OnlineUiKit.styleMiuixSecondary(new MiuixButton(baseX + col * (bw + gapX), baseY + row * (bh + gapY), bw, bh, cb.label, function()
			{
				runCustomButton(cb);
			}, OnlineUiKit.BTN_SECONDARY, OnlineUiKit.BTN_SECONDARY_HOVER, OnlineUiKit.BTN_SECONDARY_TXT, 10, 11, _camModal), 10);
			_drawerItemsGroup.add(btn);
		}
		if (_drawerPageTxt != null)
			_drawerPageTxt.text = (_drawerPage + 1) + ' / ' + maxPages;
	}

	function refreshDrawerVisibility()
	{
		if (_drawerGroup == null) return;
		_drawerGroup.visible = _drawerOpen;
		_drawerGroup.active = _drawerOpen;
		if (_drawerOpen) PsychUIInputText.focusOn = null;
	}

	function refreshAuthMode()
	{
		var info = online.OnlineServerInfo.current;
		var form = (info != null) ? info.authForm : null;
		var showDyn = (_useDynamicForm && form != null);

		if (_defaultAuthGroup != null)
		{
			_defaultAuthGroup.visible = !showDyn;
			_defaultAuthGroup.active = !showDyn;
		}
		if (_dynamicFormGroup != null)
		{
			_dynamicFormGroup.visible = showDyn;
			_dynamicFormGroup.active = showDyn;
		}

		if (!showDyn)
		{
			if (_confirmLbl != null) _confirmLbl.visible = _isRegister;
			if (_confirmField != null)
			{
				_confirmField.visible = _isRegister;
				_confirmField.active = _isRegister;
			}
			if (_confirmEyeBtn != null)
			{
				_confirmEyeBtn.visible = _isRegister;
				_confirmEyeBtn.active = _isRegister;
			}
			if (_confirmEyeIcon != null) _confirmEyeIcon.visible = _isRegister;
			if (_forgotBtn != null)
			{
				_forgotBtn.visible = !_isRegister;
				_forgotBtn.active = !_isRegister;
			}
		}

		if (_dynamicSwitchBtn != null)
		{
			var canSwitch = (form != null && !form.replaceDefault);
			_dynamicSwitchBtn.visible = canSwitch;
			_dynamicSwitchBtn.active = canSwitch;
			if (canSwitch)
				_dynamicSwitchBtn.setText(showDyn ? tr('online_auth_default', 'Use Standard Sign In') : form.switchLabel);
		}

		if (_submitBtn != null)
		{
			if (_busy)
				_submitBtn.setText(tr('online_auth_working', 'Please wait...'));
			else if (showDyn)
				_submitBtn.setText(form.submitLabel);
			else
				_submitBtn.setText(_isRegister ? tr('online_auth_register', 'Create Account') : tr('online_auth_signin', 'Sign In'));
		}
	}

	function doSubmit()
	{
		if (_busy) return;
		PsychUIInputText.focusOn = null;
		var form = (online.OnlineServerInfo.current != null) ? online.OnlineServerInfo.current.authForm : null;
		if (_useDynamicForm && form != null)
		{
			var payload:Dynamic = {};
			for (f in form.fields)
			{
				var inp = _dynInputs.get(f.id);
				var val:String = (inp != null && inp.text != null) ? inp.text : '';
				if (!f.masked) val = val.trim();
				if (f.required != false && val.length == 0)
				{
					setStatus(f.label + ' is required.', OnlineUiKit.ACCENT_RED_TXT);
					return;
				}
				Reflect.setField(payload, f.id, val);
			}
			_busy = true;
			_busyElapsed = 0;
			setStatus(tr('online_auth_connecting', 'Connecting...'), OnlineUiKit.ACCENT_CYAN);
			refreshAuthMode();
			online.OnlineServerInfo.postFormEndpointAsync(OnlineManager.getConnectedHttpBaseUrl(), form.submitEndpoint, payload, function(ok:Bool, msg:String, res:Dynamic) {
				if (!exists || !alive || _closing) return;
				_busy = false;
				var tok = (res != null && res.token != null) ? Std.string(res.token).trim() : '';
				if (ok && tok.length > 0)
				{
					OnlineManager.applyExternalAuthToken(tok, res.account);
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.65);
					finish();
				}
				else
				{
					setStatus(msg != null && msg.length > 0 ? msg : tr('online_auth_err_generic', 'Authentication error.'), OnlineUiKit.ACCENT_RED_TXT);
					FlxG.sound.play(Paths.sound('cancelMenu'), 0.55);
					refreshAuthMode();
				}
			});
			return;
		}
		var u:String = _userField.text != null ? _userField.text.trim() : '';
		var p:String = _passField.text != null ? _passField.text : '';
		if (u.length < 3 || u.length > 20)
		{
			setStatus(tr('online_auth_err_user', 'Username must be 3 to 20 characters.'), OnlineUiKit.ACCENT_RED_TXT);
			return;
		}
		if (p.length < 6)
		{
			setStatus(tr('online_auth_err_pass', 'Password must be at least 6 characters.'), OnlineUiKit.ACCENT_RED_TXT);
			return;
		}
		if (_isRegister)
		{
			var c:String = _confirmField.text != null ? _confirmField.text : '';
			if (p != c)
			{
				setStatus(tr('online_auth_err_match', 'Passwords do not match.'), OnlineUiKit.ACCENT_RED_TXT);
				return;
			}
		}

		_busy = true;
		_busyElapsed = 0;
		setStatus(tr('online_auth_connecting', 'Connecting...'), OnlineUiKit.ACCENT_CYAN);
		refreshAuthMode();
		if (_isRegister)
			OnlineManager.registerAccount(u, p);
		else
			OnlineManager.loginAccount(u, p);
	}

	function finish()
	{
		if (_closing) return;
		_closing = true;
		PsychUIInputText.focusOn = null;
		OnlineManager.onAccountUpdated = _prevOnAccountUpdated;
		OnlineManager.onAuthError = _prevOnAuthError;
		OnlineManager.onAvatarResult = _prevOnAvatarResult;
		#if mobile
		if (touchPad != null)
			touchPad.deactivate();
		#end
		var cb = _onClosed;
		_onClosed = null;
		Controls.suppressBack(0.2);
		close();
		if (cb != null) cb();
	}

	var _busyElapsed:Float = 0;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (_closing) return;
		OnlineManager.poll();
		online.competitive.CompetitiveClient.pollMainCallbacks();
		for (cd in _dynCooldowns)
		{
			if (cd.left > 0)
			{
				cd.left -= elapsed;
				var secLeft:Int = cd.left > 0 ? Std.int(Math.ceil(cd.left)) : 0;
				if (secLeft != cd.shown && cd.btn != null)
				{
					cd.shown = secLeft;
					cd.btn.setText(secLeft > 0 ? (secLeft + 's') : cd.baseLabel);
				}
			}
		}
		if (OnlineManager.isLoggedIn() && _lastAvatarVer != online.OnlineAvatarManager.version)
			rebuildEquippedAvatar();
		else if (!OnlineManager.isLoggedIn() && _useDynamicForm && _hasDynImages && _lastAvatarVer != online.OnlineAvatarManager.version)
		{
			_lastAvatarVer = online.OnlineAvatarManager.version;
			var info = online.OnlineServerInfo.current;
			if (info != null && info.authForm != null)
				rebuildDynamicForm(info.authForm, true);
		}

		if (_busy)
		{
			_busyElapsed += elapsed;
			if (_busyElapsed >= 10.0)
			{
				_busy = false;
				_busyElapsed = 0;
				FlxG.sound.play(Paths.sound('cancelMenu'), 0.55);
				setStatus(tr('online_auth_timeout', 'Server did not respond. Please try again later.'), OnlineUiKit.ACCENT_RED_TXT);
				refreshAuthMode();
			}
		}

		var typing:Bool = (PsychUIInputText.focusOn != null);
		if (!typing && (controls.BACK #if android || FlxG.android.justReleased.BACK #end))
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
			finish();
		}
	}

	override function destroy()
	{
		OnlineManager.onAccountUpdated = _prevOnAccountUpdated;
		OnlineManager.onAuthError = _prevOnAuthError;
		online.OnlineServerExt.restoreOnExtUpdated(_prevOnExtUpdated);
		online.OnlineServerInfo.onUpdated = _prevOnServerInfoUpdated;
		OnlineManager.onAvatarResult = _prevOnAvatarResult;
		super.destroy();
		if (_camModal != null)
		{
			try { FlxG.cameras.remove(_camModal, true); } catch (_:Dynamic) {}
			_camModal = null;
		}
	}
}
