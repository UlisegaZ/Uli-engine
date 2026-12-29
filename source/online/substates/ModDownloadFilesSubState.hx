package online.substates;

import backend.ModImporter;
import backend.ui.MiuixUI;
import backend.ui.MiuixUI.MiuixButton;
import backend.ui.MiuixUI.MiuixProgressBar;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import online.mods.GameBananaClient;
import online.mods.GameBananaClient.GBDownloadPage;
import online.mods.GameBananaClient.GBDownloadTask;
import online.mods.GameBananaClient.GBDriveFolderEntry;

using StringTools;

/**
 * Miuix translucent modal for downloading mods from catalog pages or Google Drive mirror links.
 */
class ModDownloadFilesSubState extends MusicBeatSubstate
{
	var _modId:Int;
	var _modTitle:String;
	var _modUrl:String;
	var _openLinkUrl:String;
	var _isDrive:Bool = false;
	var _isDriveFolder:Bool = false;
	var _loadedPage:GBDownloadPage = null;
	var _folderStack:Array<{url:String, title:String}> = [];
	var _onInstalled:String->Void;
	var _onFailed:String->Void;

	var _camModal:FlxCamera;
	var _headerTitleTxt:FlxText;
	var _listGroup:FlxGroup;
	var _statusTxt:FlxText;
	var _progressGroup:FlxGroup;
	var _progressBar:MiuixProgressBar;
	var _progressTxt:FlxText;
	var _bgBtn:MiuixButton;
	var _cancelBtn:MiuixButton;
	var _openBtn:MiuixButton;
	var _closeBtn:MiuixButton;
	var _navBackBtn:MiuixButton;

	var _activeTask:GBDownloadTask = null;
	var _closing:Bool = false;
	var _failNotified:Bool = false;
	var _panelX:Float = 0;
	var _panelY:Float = 0;
	var _panelW:Int = 760;
	var _panelH:Int = 520;

	public function new(modId:Int, modTitle:String, modUrl:String, ?onInstalled:String->Void, ?onFailed:String->Void)
	{
		super();
		_modId = modId;
		var cleanFolder = GameBananaClient.sanitizeGoogleDriveFolderUrl(modUrl);
		_isDriveFolder = (cleanFolder.length > 0);
		if (_isDriveFolder)
		{
			_modUrl = cleanFolder;
			_openLinkUrl = cleanFolder;
			_isDrive = false;
		}
		else
		{
			_modUrl = GameBananaClient.sanitizeMirrorUrl(modUrl);
			_isDrive = GameBananaClient.isGoogleDriveUrl(_modUrl);
			if (!_isDrive && _modUrl.length == 0 && modId > 0)
				_modUrl = GameBananaClient.MOD_URL_PREFIX + modId;
			_openLinkUrl = _modUrl;
		}
		_modTitle = (modTitle != null && modTitle.trim().length > 0) ? modTitle.trim() : (_isDriveFolder ? 'Google Drive Folder' : (_isDrive ? 'Google Drive Mirror' : 'Mod #$modId'));
		_onInstalled = onInstalled;
		_onFailed = onFailed;
	}

	function makeFrosted(x:Float, y:Float, w:Int, h:Int, radius:Float, tint:Int, rim:Int):FlxSprite
	{
		var sp = new FlxSprite(x, y);
		sp.loadGraphic(MiuixUI.makeRoundedBitmap(w, h, tint, radius, rim, 1.0));
		sp.antialiasing = true;
		sp.scrollFactor.set();
		sp.cameras = [_camModal];
		return sp;
	}

	override function create()
	{
		super.create();

		_camModal = new FlxCamera();
		_camModal.bgColor.alpha = 0;
		FlxG.cameras.add(_camModal, false);

		var backdrop = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		backdrop.scale.set(FlxG.width, FlxG.height);
		backdrop.updateHitbox();
		backdrop.alpha = MiuixUI.isDarkMode ? 0.62 : 0.36;
		backdrop.scrollFactor.set();
		backdrop.cameras = [_camModal];
		add(backdrop);

		_panelX = Math.floor((FlxG.width - _panelW) * 0.5);
		_panelY = Math.floor((FlxG.height - _panelH) * 0.5);

		var panelTint = MiuixUI.isDarkMode ? 0xD8141824 : 0xEBFFFFFF;
		var rowTint = MiuixUI.isDarkMode ? 0xB01D2332 : 0xDDF4F7FB;
		var rimCol = MiuixUI.isDarkMode ? 0x34FFFFFF : 0x24000000;

		add(makeFrosted(_panelX, _panelY, _panelW, _panelH, 20, panelTint, rimCol));
		add(makeFrosted(_panelX + 1, _panelY + 1, _panelW - 2, 50, 19, rowTint, 0));

		var hdrLine = new FlxSprite(_panelX, _panelY + 50).makeGraphic(_panelW, 1, rimCol);
		hdrLine.scrollFactor.set();
		hdrLine.cameras = [_camModal];
		add(hdrLine);

		_headerTitleTxt = MiuixUI.makeText(_panelX + 20, _panelY + 15, _panelW - 260, _modTitle, 16, MiuixUI.COL_ON_SURFACE, true, LEFT, _camModal);
		add(_headerTitleTxt);

		_navBackBtn = new MiuixButton(
			_panelX + _panelW - 236, _panelY + 11, 72, 28,
			'< Back',
			function() { navigateBack(); },
			MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x18000000, MiuixUI.COL_PRIMARY, MiuixUI.COL_ON_SURFACE, 9, 11, _camModal
		);
		_navBackBtn.visible = _navBackBtn.active = false;
		add(_navBackBtn);

		_openBtn = new MiuixButton(
			_panelX + _panelW - 156, _panelY + 11, 108, 28,
			'Open Link',
			function() { if (_openLinkUrl.length > 0) CoolUtil.browserLoad(_openLinkUrl); },
			MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x18000000, MiuixUI.COL_PRIMARY, MiuixUI.COL_ON_SURFACE, 9, 11, _camModal
		);
		add(_openBtn);

		_closeBtn = new MiuixButton(
			_panelX + _panelW - 40, _panelY + 11, 28, 28,
			'X',
			function() { closeModal(); },
			MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x18000000, MiuixUI.COL_ERROR, MiuixUI.COL_ON_SURFACE, 9, 12, _camModal
		);
		add(_closeBtn);

		_statusTxt = MiuixUI.makeText(_panelX + 24, _panelY + 66, _panelW - 48, _isDriveFolder ? 'Loading Google Drive folder...' : (_isDrive ? 'Ready to download from Google Drive mirror...' : 'Loading mirror files...'), 13, MiuixUI.COL_SUMMARY, false, LEFT, _camModal);
		add(_statusTxt);

		_listGroup = new FlxGroup();
		add(_listGroup);

		// Bottom download progress bar (continues in background when closed)
		_progressGroup = new FlxGroup();
		add(_progressGroup);
		_progressGroup.add(makeFrosted(_panelX + 18, _panelY + _panelH - 74, _panelW - 36, 58, 14, rowTint, rimCol));
		_progressTxt = MiuixUI.makeText(_panelX + 32, _panelY + _panelH - 65, _panelW - 266, '', 12, MiuixUI.COL_ON_SURFACE, true, LEFT, _camModal);
		_progressGroup.add(_progressTxt);
		_progressBar = new MiuixProgressBar(_panelX + 32, _panelY + _panelH - 36, _panelW - 266, 10, MiuixUI.COL_PRIMARY, _camModal);
		_progressGroup.add(_progressBar);

		_bgBtn = new MiuixButton(
			_panelX + _panelW - 224, _panelY + _panelH - 59, 102, 30,
			'Background',
			function() { closeModal(); },
			MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x18000000, MiuixUI.COL_PRIMARY, MiuixUI.COL_ON_SURFACE, 9, 10, _camModal
		);
		_progressGroup.add(_bgBtn);

		_cancelBtn = new MiuixButton(
			_panelX + _panelW - 114, _panelY + _panelH - 59, 82, 30,
			'Cancel',
			function() {
				if (_activeTask != null && !_activeTask.done)
					_activeTask.cancel();
				else
					closeModal();
			},
			MiuixUI.COL_ERROR_BG, MiuixUI.COL_ERROR, MiuixUI.COL_ERROR_TXT, 9, 11, _camModal
		);
		_progressGroup.add(_cancelBtn);
		_progressGroup.visible = false;

		var existing = GameBananaClient.findTaskByModUrl(_modUrl);
		if (existing != null)
		{
			_activeTask = existing;
			_progressGroup.visible = true;
		}

		if (_isDriveFolder)
		{
			loadDriveFolder(_modUrl, _modTitle, false);
			return;
		}

		if (_isDrive)
		{
			populateDriveFile();
			if (_activeTask == null)
				startDriveDownload();
			return;
		}

		GameBananaClient.getModDownloads(_modId, function(page:GBDownloadPage, err:String) {
			if (_closing) return;
			if (err != null || page == null)
			{
				_statusTxt.text = 'Failed to fetch files: ' + (err != null ? err : 'Unknown error');
				_statusTxt.color = MiuixUI.COL_ERROR;
				notifyFailure(err != null ? err : 'Mirror unavailable');
				return;
			}
			if (page.trashed || page.withheld)
			{
				_statusTxt.text = 'This mirror item is unavailable or removed.';
				_statusTxt.color = MiuixUI.COL_ERROR;
				notifyFailure('Mirror unavailable');
				return;
			}
			_loadedPage = page;
			populateFiles(page);
		});
	}

	function notifyFailure(reason:String)
	{
		if (_failNotified) return;
		_failNotified = true;
		var cb = _onFailed;
		if (cb != null) cb(reason);
	}

	function populateDriveFile()
	{
		_listGroup.clear();
		_statusTxt.visible = false;
		var rx:Float = _panelX + 20;
		var ry:Float = _panelY + 66;
		var rowW:Int = _panelW - 40;
		var rowTint = MiuixUI.isDarkMode ? 0xB01D2332 : 0xDDF4F7FB;
		var rimCol = MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x20000000;

		_listGroup.add(MiuixUI.makeText(rx, ry, rowW, 'GOOGLE DRIVE MIRROR', 11, MiuixUI.COL_SUMMARY, true, LEFT, _camModal));
		ry += 24;
		_listGroup.add(makeFrosted(rx, ry, rowW, 64, 12, rowTint, rimCol));
		_listGroup.add(MiuixUI.makeText(rx + 16, ry + 11, rowW - 140, _modTitle, 13, MiuixUI.COL_ON_SURFACE, true, LEFT, _camModal));
		_listGroup.add(MiuixUI.makeText(rx + 16, ry + 33, rowW - 140, 'Direct archive download via Google Drive', 11, MiuixUI.COL_SUMMARY, false, LEFT, _camModal));
		_listGroup.add(new MiuixButton(
			rx + rowW - 110, ry + 17, 96, 30,
			'Download',
			function() { startDriveDownload(); },
			MiuixUI.COL_PRIMARY, MiuixUI.COL_PRIMARY_HOVER, FlxColor.WHITE, 9, 11, _camModal
		));
	}

	function populateFiles(page:GBDownloadPage)
	{
		_listGroup.clear();
		_statusTxt.visible = false;

		var ry:Float = _panelY + 64;
		var rowW:Int = _panelW - 40;
		var rx:Float = _panelX + 20;
		var rowTint = MiuixUI.isDarkMode ? 0xB01D2332 : 0xDDF4F7FB;
		var rimCol = MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x20000000;

		_listGroup.add(MiuixUI.makeText(rx, ry, rowW, 'MAIN FILES', 11, MiuixUI.COL_SUMMARY, true, LEFT, _camModal));
		ry += 22;

		if (page.files.length == 0)
		{
			_listGroup.add(MiuixUI.makeText(rx, ry, rowW, 'No main archive files listed.', 12, MiuixUI.COL_SUMMARY, false, LEFT, _camModal));
			ry += 30;
		}
		else
		{
			var shown = 0;
			for (f in page.files)
			{
				if (shown >= 6) break;
				shown++;
				var rowH = 54;
				_listGroup.add(makeFrosted(rx, ry, rowW, rowH, 12, f.supported ? rowTint : 0x6612151E, rimCol));

				var nameCol = f.supported ? MiuixUI.COL_ON_SURFACE : MiuixUI.COL_SUMMARY;
				_listGroup.add(MiuixUI.makeText(rx + 14, ry + 8, rowW - 220, f.name, 13, nameCol, true, LEFT, _camModal));

				var sub = f.supported
					? ((f.description != null && f.description.trim().length > 0) ? f.description.trim() : 'Archive ready for auto-install')
					: '.7z is not supported for auto-install (open link in browser)';
				var subCol = f.supported ? MiuixUI.COL_SUMMARY : MiuixUI.COL_WARN;
				_listGroup.add(MiuixUI.makeText(rx + 14, ry + 28, rowW - 220, sub, 11, subCol, false, LEFT, _camModal));

				var szTxt = GameBananaClient.formatBytes(f.size);
				_listGroup.add(MiuixUI.makeText(rx + rowW - 202, ry + 19, 86, szTxt, 11, nameCol, true, RIGHT, _camModal));

				if (f.supported)
				{
					var capFile = f;
					_listGroup.add(new MiuixButton(
						rx + rowW - 106, ry + 12, 94, 30,
						'Download',
						function() { startDownload(capFile.url, capFile.name); },
						MiuixUI.COL_PRIMARY, MiuixUI.COL_PRIMARY_HOVER, FlxColor.WHITE, 9, 11, _camModal
					));
				}
				else
				{
					_listGroup.add(new MiuixButton(
						rx + rowW - 106, ry + 12, 94, 30,
						'Open Link',
						function() { if (_modUrl.length > 0) CoolUtil.browserLoad(_modUrl); },
						MiuixUI.COL_WARN_BG, MiuixUI.COL_WARN, MiuixUI.COL_WARN, 9, 10, _camModal
					));
				}

				ry += rowH + 8;
			}
		}

		if (page.altSources.length > 0)
		{
			var maxY:Float = _panelY + _panelH - 86;
			if (ry + 30 < maxY)
			{
				ry += 8;
				_listGroup.add(MiuixUI.makeText(rx, ry, rowW, 'ALTERNATE SOURCES', 11, MiuixUI.COL_SUMMARY, true, LEFT, _camModal));
				ry += 22;

				var shownAlt = 0;
				for (a in page.altSources)
				{
					if (shownAlt >= 5) break;
					var altH = 46;
					if (ry + altH > maxY) break;
					shownAlt++;
					var isAltDriveFolder = GameBananaClient.isGoogleDriveFolderUrl(a.url);
					var isAltDriveFile = !isAltDriveFolder && GameBananaClient.isGoogleDriveUrl(a.url);
					_listGroup.add(makeFrosted(rx, ry, rowW, altH, 10, rowTint, rimCol));
					var desc = (a.description != null && a.description.trim().length > 0) ? a.description.trim() : 'Alternate Mirror';
					if (isAltDriveFolder || isAltDriveFile)
					{
						_listGroup.add(MiuixUI.makeText(rx + 14, ry + 7, rowW - 140, desc, 12, MiuixUI.COL_ON_SURFACE, true, LEFT, _camModal));
						_listGroup.add(MiuixUI.makeText(rx + 14, ry + 24, rowW - 140, isAltDriveFolder ? 'Google Drive folder — browse & download in-app' : 'Google Drive file — direct download in-app', 10, MiuixUI.COL_SUMMARY, false, LEFT, _camModal));
					}
					else
					{
						_listGroup.add(MiuixUI.makeText(rx + 14, ry + 14, rowW - 140, desc, 12, MiuixUI.COL_ON_SURFACE, true, LEFT, _camModal));
					}
					var capUrl = a.url;
					var capDesc = desc;
					if (isAltDriveFolder)
					{
						_listGroup.add(new MiuixButton(
							rx + rowW - 116, ry + 9, 104, 28,
							'Open Folder',
							function() { loadDriveFolder(capUrl, capDesc, true); },
							MiuixUI.COL_PRIMARY, MiuixUI.COL_PRIMARY_HOVER, FlxColor.WHITE, 8, 10, _camModal
						));
					}
					else if (isAltDriveFile)
					{
						_listGroup.add(new MiuixButton(
							rx + rowW - 116, ry + 9, 104, 28,
							'Download',
							function() { startDriveUrlDownload(capUrl, capDesc); },
							MiuixUI.COL_PRIMARY, MiuixUI.COL_PRIMARY_HOVER, FlxColor.WHITE, 8, 10, _camModal
						));
					}
					else
					{
						_listGroup.add(new MiuixButton(
							rx + rowW - 116, ry + 9, 104, 28,
							'Open Link',
							function() { CoolUtil.browserLoad(capUrl); },
							MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x18000000, MiuixUI.COL_PRIMARY, MiuixUI.COL_ON_SURFACE, 8, 10, _camModal
						));
					}
					ry += altH + 7;
				}
			}
		}
	}

	function loadDriveFolder(folderUrl:String, label:String, pushBack:Bool)
	{
		var clean = GameBananaClient.sanitizeGoogleDriveFolderUrl(folderUrl);
		if (clean.length == 0) return;
		if (pushBack)
			_folderStack.push({url: _openLinkUrl, title: _headerTitleTxt != null ? _headerTitleTxt.text : _modTitle});
		_openLinkUrl = clean;
		if (_navBackBtn != null)
			_navBackBtn.visible = _navBackBtn.active = (_folderStack.length > 0);
		if (_headerTitleTxt != null)
			_headerTitleTxt.text = (label != null && label.trim().length > 0) ? label.trim() : 'Google Drive Folder';
		_listGroup.clear();
		_statusTxt.visible = true;
		_statusTxt.color = MiuixUI.COL_SUMMARY;
		_statusTxt.text = 'Loading Google Drive folder...';

		GameBananaClient.listGoogleDriveFolder(clean, function(title:String, entries:Array<GBDriveFolderEntry>, err:String) {
			if (_closing || _openLinkUrl != clean) return;
			if (err != null || entries == null)
			{
				_statusTxt.text = 'Folder error: ' + (err != null ? err : 'Unknown error');
				_statusTxt.color = MiuixUI.COL_ERROR;
				return;
			}
			if (title != null && title.trim().length > 0 && _headerTitleTxt != null)
				_headerTitleTxt.text = title.trim();
			populateDriveFolder(entries, title);
		});
	}

	function populateDriveFolder(entries:Array<GBDriveFolderEntry>, folderTitle:String)
	{
		_listGroup.clear();
		_statusTxt.visible = false;

		var rx:Float = _panelX + 20;
		var ry:Float = _panelY + 64;
		var rowW:Int = _panelW - 40;
		var maxY:Float = _panelY + _panelH - 84;
		var rowTint = MiuixUI.isDarkMode ? 0xB01D2332 : 0xDDF4F7FB;
		var rimCol = MiuixUI.isDarkMode ? 0x2CFFFFFF : 0x20000000;

		var hdrLabel = (folderTitle != null && folderTitle.trim().length > 0)
			? ('GOOGLE DRIVE FOLDER  -  ' + folderTitle.trim().toUpperCase())
			: 'GOOGLE DRIVE FOLDER';
		_listGroup.add(MiuixUI.makeText(rx, ry, rowW, hdrLabel, 11, MiuixUI.COL_SUMMARY, true, LEFT, _camModal));
		ry += 22;

		if (entries.length == 0)
		{
			_listGroup.add(MiuixUI.makeText(rx, ry, rowW, 'No files found in this public Google Drive folder.', 12, MiuixUI.COL_SUMMARY, false, LEFT, _camModal));
			return;
		}

		for (entry in entries)
		{
			var rowH = 54;
			if (ry + rowH > maxY) break;
			var okRow = entry.isFolder || entry.supported;
			_listGroup.add(makeFrosted(rx, ry, rowW, rowH, 12, okRow ? rowTint : 0x6612151E, rimCol));

			var nameCol = okRow ? MiuixUI.COL_ON_SURFACE : MiuixUI.COL_SUMMARY;
			_listGroup.add(MiuixUI.makeText(rx + 14, ry + 8, rowW - 140, entry.name, 13, nameCol, true, LEFT, _camModal));

			var sub = entry.isFolder
				? 'Subfolder — open in-app'
				: (entry.supported ? 'Google Drive archive ready for auto-install' : 'Unsupported file type (.7z / non-archive)');
			var subCol = entry.isFolder ? MiuixUI.COL_PRIMARY : (entry.supported ? MiuixUI.COL_SUMMARY : MiuixUI.COL_WARN);
			_listGroup.add(MiuixUI.makeText(rx + 14, ry + 28, rowW - 140, sub, 11, subCol, false, LEFT, _camModal));

			var capEntry = entry;
			if (entry.isFolder)
			{
				_listGroup.add(new MiuixButton(
					rx + rowW - 116, ry + 12, 104, 30,
					'Open Folder',
					function() { loadDriveFolder(capEntry.url, capEntry.name, true); },
					MiuixUI.COL_PRIMARY, MiuixUI.COL_PRIMARY_HOVER, FlxColor.WHITE, 9, 10, _camModal
				));
			}
			else if (entry.supported)
			{
				_listGroup.add(new MiuixButton(
					rx + rowW - 116, ry + 12, 104, 30,
					'Download',
					function() { startDriveUrlDownload(capEntry.url, capEntry.name, capEntry.name); },
					MiuixUI.COL_PRIMARY, MiuixUI.COL_PRIMARY_HOVER, FlxColor.WHITE, 9, 11, _camModal
				));
			}
			else
			{
				_listGroup.add(new MiuixButton(
					rx + rowW - 116, ry + 12, 104, 30,
					'Open Link',
					function() { CoolUtil.browserLoad(capEntry.url); },
					MiuixUI.COL_WARN_BG, MiuixUI.COL_WARN, MiuixUI.COL_WARN, 9, 10, _camModal
				));
			}
			ry += rowH + 8;
		}
	}

	function navigateBack()
	{
		if (_folderStack.length == 0)
		{
			closeModal();
			return;
		}
		var prev = _folderStack.pop();
		if (_navBackBtn != null)
			_navBackBtn.visible = _navBackBtn.active = (_folderStack.length > 0);
		if (prev != null && GameBananaClient.isGoogleDriveFolderUrl(prev.url))
		{
			loadDriveFolder(prev.url, prev.title, false);
		}
		else if (_loadedPage != null)
		{
			_openLinkUrl = _modUrl;
			if (_headerTitleTxt != null) _headerTitleTxt.text = _modTitle;
			populateFiles(_loadedPage);
		}
	}

	function startDriveUrlDownload(driveUrl:String, label:String, ?fileNameHint:String = '')
	{
		if (_closing) return;
		_failNotified = false;
		var gbOverride = (_modId > 0) ? GameBananaClient.sanitizeModPageUrl(_modUrl) : '';
		var useTitle = (gbOverride.length > 0) ? _modTitle : label;
		_activeTask = GameBananaClient.startGoogleDriveDownload(
			driveUrl,
			useTitle,
			_onInstalled,
			function(err:String) { notifyFailure(err); },
			fileNameHint,
			gbOverride
		);
		_progressGroup.visible = true;
		_progressBar.progress = _activeTask.progress;
		_progressTxt.text = _activeTask.phase;
		_progressTxt.color = MiuixUI.COL_ON_SURFACE;
	}

	function startDriveDownload()
	{
		if (_closing) return;
		_failNotified = false;
		_activeTask = GameBananaClient.startGoogleDriveDownload(_modUrl, _modTitle, _onInstalled, function(err:String) {
			notifyFailure(err);
		});
		_progressGroup.visible = true;
		_progressBar.progress = _activeTask.progress;
		_progressTxt.text = _activeTask.phase;
		_progressTxt.color = MiuixUI.COL_ON_SURFACE;
	}

	function startDownload(url:String, fileName:String)
	{
		if (_closing) return;
		_failNotified = false;
		_activeTask = GameBananaClient.startBackgroundDownload(url, fileName, _modTitle, _modUrl, _onInstalled, function(err:String) {
			notifyFailure(err);
		});
		_progressGroup.visible = true;
		_progressBar.progress = _activeTask.progress;
		_progressTxt.text = _activeTask.phase;
		_progressTxt.color = MiuixUI.COL_ON_SURFACE;
	}

	function closeModal()
	{
		if (_closing) return;
		// Keep _activeTask alive in background so downloads finish seamlessly
		_closing = true;
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.45);
		Controls.suppressBack(0.2);
		close();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		GameBananaClient.pollMainCallbacks();
		ModImporter.pollMainThreadCallbacks();
		if (_closing) return;

		if (_activeTask != null)
		{
			_progressGroup.visible = true;
			if (!_activeTask.done && _activeTask.phase == 'Downloading...')
			{
				_progressBar.progress = _activeTask.progress;
				var txt = _activeTask.total > 0
					? '${Math.round(_activeTask.progress * 100)}%  ·  ${GameBananaClient.formatBytes(_activeTask.got)} / ${GameBananaClient.formatBytes(_activeTask.total)}'
					: GameBananaClient.formatBytes(_activeTask.got);
				if (_activeTask.speedBps > 1024)
					txt += '  ·  ${GameBananaClient.formatBytes(_activeTask.speedBps)}/s';
				var eta = GameBananaClient.formatEta(_activeTask.etaSec);
				if (eta.length > 0) txt += '  ·  $eta';
				_progressTxt.text = txt;
				_progressTxt.color = MiuixUI.COL_ON_SURFACE;
			}
			else
			{
				_progressBar.progress = _activeTask.done ? 1.0 : _activeTask.progress;
				_progressTxt.text = _activeTask.phase;
				if (_activeTask.done)
					_progressTxt.color = _activeTask.ok ? MiuixUI.COL_SUCCESS : MiuixUI.COL_ERROR;
				else
					_progressTxt.color = MiuixUI.COL_ON_SURFACE;
			}
		}

		if (controls.BACK #if android || FlxG.android.justReleased.BACK #end)
		{
			if (_folderStack.length > 0) navigateBack();
			else closeModal();
		}
	}

	override function destroy()
	{
		var cam = _camModal;
		_camModal = null;
		super.destroy();
		if (cam != null)
		{
			if (FlxG.cameras.list.contains(cam))
				FlxG.cameras.remove(cam, true);
			else
				cam.destroy();
		}
	}
}
