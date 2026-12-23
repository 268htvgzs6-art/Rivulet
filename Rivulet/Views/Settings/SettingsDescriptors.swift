// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  SettingsDescriptors.swift
//  Rivulet
//
//  Per-setting descriptors for the split settings left panel
//

import UIKit

// MARK: - Setting Descriptor

struct SettingDescriptor {
    let icon: String
    let description: String

    /// A literal `description` is extracted to the string catalog.
    init(icon: String, description: String.LocalizationValue) {
        self.icon = icon
        self.description = String(localized: description)
    }
}

// MARK: - Descriptor Store

enum SettingsDescriptorStore {
    private static let embyName = MediaProviderKind.emby.displayName

    static func descriptor(for id: String) -> SettingDescriptor? {
        if let exact = descriptors[id] { return exact }
        // Rows built per item at runtime carry the item's identity in their id,
        // so they cannot have their own entry. Fall back on the row KIND, which
        // is what the panel wants to explain anyway.
        if id.hasPrefix("homeRow_") { return descriptors["homeRowItem"] }
        if id.hasPrefix("pinnedCollection_") { return descriptors["pinnedCollection"] }
        if id.hasPrefix("homePlaylist_") { return descriptors["homePlaylist"] }
        if id.hasPrefix("fav_") { return descriptors["liveTVFavoriteRow"] }
        if id.hasPrefix("cfw_"), id != "cfw_add" { return descriptors["customWordRow"] }
        if id.hasPrefix("sq_") { return descriptors["streamingQualityOption"] }
        if id.hasPrefix("al_") { return descriptors["audioLanguage"] }
        if id.hasPrefix("sl_") { return descriptors["subtitleLanguage"] }
        if id.hasPrefix("hs_") { return descriptors["heightSpeakers"] }
        if id == "dv7_dualLayer" { return descriptors["dolbyVisionDualLayer"] }
        if id.hasPrefix("dv7_") { return descriptors["dolbyVision"] }
        if id.hasPrefix("sm_") { return descriptors["subtitleMode"] }
        if id.hasPrefix("sf_") { return descriptors["subtitleFont"] }
        if id.hasPrefix("ss_") { return descriptors["subtitleSize"] }
        if id.hasPrefix("ai_") { return descriptors["appIcon"] }
        if id.hasPrefix("hh_") { return descriptors["homeHero"] }
        if id.hasPrefix("dr_") { return descriptors["detailRating"] }
        if id.hasPrefix("alim_") { return descriptors["autoplayLimit"] }
        if id.hasPrefix("ac_") { return descriptors["autoplayCountdown"] }
        if id.hasPrefix("si_") { return descriptors["skipLength"] }
        if id.hasPrefix("sbi_") { return descriptors["skipBackLength"] }
        if id.hasPrefix("cfs_") { return descriptors["profanityStrength"] }
        if id.hasPrefix("plexServer_") { return descriptors["plexServerOption"] }
        if id.hasPrefix("lib_") { return descriptors["libraryRow"] }
        if id.hasPrefix("sb_#livetv") { return descriptors["sidebarLiveTVRow"] }
        if id.hasPrefix("sb_") { return descriptors["sidebarAppRow"] }
        return nil
    }

    static let descriptors: [String: SettingDescriptor] = [
        // MARK: Root Categories
        "cat_appearance": SettingDescriptor(
            icon: "paintbrush.fill",
            description: "How Rivulet looks: the sidebar, Home, libraries, movie and show pages, and Live TV."
        ),
        "cat_playback": SettingDescriptor(
            icon: "play.fill",
            description: "How videos play: language, subtitles, quality, skip buttons and what plays next."
        ),
        "cat_audioSubtitles": SettingDescriptor(
            icon: "captions.bubble",
            description: "The language you hear, when subtitles show, and how they look."
        ),
        "cat_pictureSound": SettingDescriptor(
            icon: "4k.tv",
            description: "Dolby Vision, sharper low-resolution video, and sound for your speakers."
        ),
        "cat_skippingAutoplay": SettingDescriptor(
            icon: "forward.end.alt",
            description: "How far the remote skips, the skip buttons for intros, ads and recaps, and what plays next."
        ),
        "cat_qualityFiltering": SettingDescriptor(
            icon: "slider.horizontal.3",
            description: "Streaming quality at home and away, and the filter for language and scenes."
        ),
        "cat_liveTV": SettingDescriptor(
            icon: "tv.fill",
            description: "Add Live TV sources, order your favorite channels and choose how Live TV looks."
        ),
        "cat_photos": SettingDescriptor(
            icon: "photo.on.rectangle",
            description: "How photo slideshows play."
        ),
        "photoSlideInterval": SettingDescriptor(
            icon: "timer",
            description: "How long each photo stays on screen in a slideshow."
        ),
        "photoSlideTransition": SettingDescriptor(
            icon: "sparkles.rectangle.stack",
            description: "How one photo changes to the next. Dissolve fades between them. Pan and Zoom also moves slowly across each photo."
        ),
        "photoSlidePlaysClips": SettingDescriptor(
            icon: "video",
            description: "On: videos in an album play in full during a slideshow. Off: the slideshow skips them."
        ),
        "cat_music": SettingDescriptor(
            icon: "music.note",
            description: "How music plays."
        ),
        "musicLoudnessLeveling": SettingDescriptor(
            icon: "speaker.wave.2",
            description: "Plays every song at about the same volume. Works with Plex, and with Jellyfin once its music library is scanned for loudness (LUFS). Not Emby."
        ),
        "cat_servers": SettingDescriptor(
            icon: "server.rack",
            description: "Sign in to Plex, Jellyfin or Emby, and choose which servers Rivulet uses."
        ),
        "cat_about": SettingDescriptor(
            icon: "info.circle.fill",
            description: "Version, release notes, privacy switches and tools for reporting a problem."
        ),

        // MARK: Appearance
        "libraries": SettingDescriptor(
            icon: "sidebar.squares.left",
            description: "Choose what shows in the sidebar and in what order. A library you hide here also leaves Home."
        ),
        "resetSidebar": SettingDescriptor(
            icon: "arrow.counterclockwise",
            description: "Puts the sidebar back in its original order and shows everything you hid."
        ),
        "sidebarAppRow": SettingDescriptor(
            icon: "sidebar.squares.left",
            description: "Select to show or hide this item in the sidebar. Hold Select to move it up or down."
        ),
        "sidebarLiveTVRow": SettingDescriptor(
            icon: "tv",
            description: "Hold Select to move Live TV up or down. It leaves the sidebar only when all Live TV sources are removed."
        ),
        "libraryRow": SettingDescriptor(
            icon: "sidebar.squares.left",
            description: "Select to show or hide this library in the sidebar and on Home. Hold Select to move it up or down."
        ),
        "addAllLibraries": SettingDescriptor(
            icon: "plus.circle",
            description: "Shows every library in the sidebar and on Home."
        ),
        "removeAllLibraries": SettingDescriptor(
            icon: "minus.circle",
            description: "Hides every library from the sidebar and Home. Select a library to bring it back."
        ),
        "appIcon": SettingDescriptor(
            icon: "app.badge",
            description: "Choose Rivulet's icon on the Apple TV Home Screen."
        ),

        "homeRows": SettingDescriptor(
            icon: "rectangle.grid.1x2",
            description: "Choose which rows show on Home and in what order."
        ),
        "resetHomeRows": SettingDescriptor(
            icon: "arrow.counterclockwise",
            description: "Puts Home's rows back in their original order and shows hidden ones. Favorites and playlist rows turn off; pinned collections stay."
        ),
        "homeRowItem": SettingDescriptor(
            icon: "rectangle.grid.1x2",
            description: "Select to show or hide this row on Home. Hold Select to move it up or down."
        ),
        "pinnedCollection": SettingDescriptor(
            icon: "pin",
            description: "A collection you pinned. Hold Select to move it, or Select to unpin it."
        ),
        "homePlaylist": SettingDescriptor(
            icon: "music.note.list",
            description: "Select to show or hide this playlist as a row on Home. Once shown, hold Select to move it."
        ),
        "homeFavoriteMovies": SettingDescriptor(
            icon: "star",
            description: "Select to show or hide a row of your favorite movies on Home. Once shown, hold Select to move it."
        ),
        "homeFavoriteShows": SettingDescriptor(
            icon: "star",
            description: "Select to show or hide a row of your favorite TV shows on Home. Once shown, hold Select to move it."
        ),
        "homeFavoriteChannels": SettingDescriptor(
            icon: "star",
            description: "Select to show or hide a row of your favorite Live TV channels on Home. Once shown, hold Select to move it."
        ),
        "resetHomeHero": SettingDescriptor(
            icon: "arrow.counterclockwise",
            description: "Sets the top banner back to Trending only, with no playlists."
        ),
        "homeHero": SettingDescriptor(
            icon: "sparkles.rectangle.stack",
            description: "The large banner at the top of Home. Choose what it shows. Pick several to mix them, or turn all off to hide it."
        ),
        "topShelfStyle": SettingDescriptor(
            icon: "tv",
            description: "What the Apple TV Home Screen shows above Rivulet when its icon is in the top row: a row of posters, or full-screen artwork."
        ),
        "skipPreview": SettingDescriptor(
            icon: "rectangle.expand.vertical",
            description: "On: picking a movie or show on Home opens its full page at once. Off: a preview card opens first. Libraries and Search always open the full page."
        ),
        "posterSpotlight": SettingDescriptor(
            icon: "photo",
            description: "Rest on a poster this long and the page fades away to show that title's big background picture. Off turns it off."
        ),
        "detailRating": SettingDescriptor(
            icon: "star.leadinghalf.filled",
            description: "The score shown on a movie or show's page, like IMDb. A title without that score shows none, or your Jellyfin or Emby server's own rating."
        ),
        "seasonStyle": SettingDescriptor(
            icon: "rectangle.grid.3x1",
            description: "How a show's seasons are laid out. Posters: one poster per season; pick one to see its episodes. Episode Row: every episode in one row."
        ),
        "themeMusic": SettingDescriptor(
            icon: "music.note",
            description: "Plays a TV show's theme song softly while you browse its pages. It stops when you leave or start watching."
        ),
        "themeMusicVolume": SettingDescriptor(
            icon: "speaker.wave.2",
            description: "How loud the theme song plays, as a share of your TV's volume."
        ),
        "animeScores": SettingDescriptor(
            icon: "star.circle",
            description: "Shows the MyAnimeList score next to the rating on an anime's page. The scores are built into the app, so nothing is looked up online."
        ),
        "libraryHero": SettingDescriptor(
            icon: "rectangle.stack",
            description: "Shows a large banner of featured titles at the top of each library."
        ),
        "recentRows": SettingDescriptor(
            icon: "clock.arrow.trianglehead.counterclockwise.rotate.90",
            description: "Shows a row of recently added titles in each library."
        ),
        "personalizedRecs": SettingDescriptor(
            icon: "person.3",
            description: "Adds a row to Home with unwatched movies and shows from your Plex libraries, picked to match what you watch."
        ),
        "easterEggs": SettingDescriptor(
            icon: "sparkles",
            description: "Small seasonal extras on Home: bats on Halloween, and a Year in Review of what you watched from December to mid-January."
        ),
        // MARK: Playback
        "autoSkipIntro": SettingDescriptor(
            icon: "play.circle",
            description: "What happens when a show's intro starts. Button: shows Skip Intro for you to press. Auto-Skip: skips it after a short countdown. Off: nothing."
        ),
        "autoSkipAds": SettingDescriptor(
            icon: "forward.frame",
            description: "What happens when an ad break starts. Button: shows Skip Ad for you to press. Auto-Skip: skips it after a short countdown. Off: nothing."
        ),
        "autoSkipRecap": SettingDescriptor(
            icon: "backward.end.circle",
            description: "What happens when a \"previously on\" recap starts. Button: shows Skip Recap. Auto-Skip: skips it. Off: nothing. On Plex, needs Find Skip Times Online."
        ),
        "useIntroDB": SettingDescriptor(
            icon: "magnifyingglass",
            description: "When your server doesn't know where an episode's intro, recap or credits are, looks them up at introdb.app. That site sees which episode you play."
        ),
        "promptResumeOrRestart": SettingDescriptor(
            icon: "questionmark.circle",
            description: "When you pick something from Continue Watching, asks whether to resume or start over. Needs Instant Resume on."
        ),
        "pauseScreen": SettingDescriptor(
            icon: "pause.rectangle",
            description: "While paused, dims the video and shows the title's details, then its artwork."
        ),
        "instantResume": SettingDescriptor(
            icon: "play.rectangle.on.rectangle",
            description: "On: picking something in Continue Watching plays it at once from where you stopped. Off: its preview card opens first."
        ),
        "homeStreamingQuality": SettingDescriptor(
            icon: "house.fill",
            description: "Video quality when your server is on your home network. Original plays the file as is, at full quality."
        ),
        "awayStreamingQuality": SettingDescriptor(
            icon: "antenna.radiowaves.left.and.right",
            description: "Video quality when your server is reached over the internet. Auto lowers quality only if your connection is too slow."
        ),
        "streamingQualityOption": SettingDescriptor(
            icon: "dial.medium",
            description: "Original: the file as is, best quality. Auto: lowers quality only when needed. A number: converts anything above it, which drops HDR and Dolby Atmos."
        ),
        "audioLanguage": SettingDescriptor(
            icon: "waveform",
            description: "The audio language when a title has several. Original: the title's own. Plex Account: your Plex setting. A pick in the player stays with that show or film."
        ),
        "subtitleMode": SettingDescriptor(
            icon: "captions.bubble",
            description: "When subtitles show. Foreign Language Only: when the audio isn't English or your subtitle language. Always: on everything. Off: never."
        ),
        "subtitleLanguage": SettingDescriptor(
            icon: "globe",
            description: "The language subtitles are shown in. A foreign title without it shows English ones. A pick in the player stays with that show or film."
        ),
        "subtitleSDH": SettingDescriptor(
            icon: "ear",
            description: "Prefers subtitles made for deaf viewers (SDH), which also describe sounds and say who is speaking."
        ),
        "subtitleFont": SettingDescriptor(
            icon: "textformat",
            description: "The font for plain subtitles. Fonts marked Download are fetched from Apple when picked. Styled subtitles (ASS) keep their own font."
        ),
        "subtitleSize": SettingDescriptor(
            icon: "textformat.size",
            description: "Makes subtitles bigger or smaller. 100% is the size set in Apple TV Settings > Accessibility > Subtitles. Works on every subtitle type."
        ),
        "subtitleBrightness": SettingDescriptor(
            icon: "sun.min",
            description: "Dims subtitles when white text is too bright. 100% is full brightness. Works on every subtitle type."
        ),
        "generatedSubtitles": SettingDescriptor(
            icon: "captions.bubble",
            description: "Writes English subtitles from a title's dialogue when it has none in your language. Needs Show Subtitles set to Always. Downloads 230 MB once."
        ),
        "heightSpeakers": SettingDescriptor(
            icon: "hifispeaker.2",
            description: "Pick your speaker layout if you have height (ceiling) speakers, so Dolby Atmos and DTS:X play their overhead sound. Off plays 7.1 without height."
        ),
        "upscaleLowResolution": SettingDescriptor(
            icon: "sparkles.tv",
            description: "Makes SD and 720p video look sharper with Apple's upscaler. Uses more power. HDR, Dolby Vision and Live TV are not changed."
        ),
        "stereoWithSubwoofer": SettingDescriptor(
            icon: "hifispeaker.2",
            description: "For two speakers plus a subwoofer (2.1): plays surround sound as stereo, with the bass channel mixed into left and right."
        ),
        "dolbyVision": SettingDescriptor(
            icon: "4k.tv",
            description: "Only for Dolby Vision films copied from UHD Blu-ray (Profile 7). Best to worst: Dual Layer, FEL Curves, Standard. HDR10 plays without Dolby Vision."
        ),
        "dolbyVisionDualLayer": SettingDescriptor(
            icon: "4k.tv",
            description: "The most accurate picture: plays both layers. No AirPlay or Picture in Picture, and Atmos in Dolby Digital Plus plays without height."
        ),
        "autoplayCountdown": SettingDescriptor(
            icon: "forward.end.alt",
            description: "How long to wait before the next episode plays by itself. Off: the next episode never starts on its own."
        ),
        "autoplayLimit": SettingDescriptor(
            icon: "moon.zzz",
            description: "How many more episodes can play by themselves after the one you chose, so a show doesn't run all night. Off: no limit."
        ),
        "skipLength": SettingDescriptor(
            icon: "forward.fill",
            description: "How far one press of Right on the remote jumps ahead while watching."
        ),
        "skipBackLength": SettingDescriptor(
            icon: "backward.fill",
            description: "How far one press of Left on the remote jumps back while watching."
        ),
        "cinemaTrailers": SettingDescriptor(
            icon: "film.stack",
            description: "Plays this many trailers and your Plex server's pre-roll video before a movie you start from the beginning. Plex chooses which ones."
        ),
        "atTheCredits": SettingDescriptor(
            icon: "rectangle.stack",
            description: "What happens when the credits start. Up Next: shows the next episode card. Skip Button: shows only Skip Credits. Off: nothing until the end."
        ),

        // MARK: Live TV
        "combineSources": SettingDescriptor(
            icon: "square.stack.3d.down.right",
            description: "Shows channels from all your Live TV sources together under one Live TV item in the sidebar."
        ),
        "defaultLayout": SettingDescriptor(
            icon: "tv",
            description: "What Live TV shows first. Guide: a grid of channels by time. What's On: rows of what is on now, with multiview."
        ),
        "liveTVFavorites": SettingDescriptor(
            icon: "star.fill",
            description: "Put your favorite channels in order. To add one, hold Select on a channel in What's On or the Guide."
        ),
        "liveTVFavoriteRow": SettingDescriptor(
            icon: "star.fill",
            description: "Hold Select to move this channel, then Select to drop it. Select alone removes it. Favorites from Plex come after these."
        ),
        "noLiveTVFavorites": SettingDescriptor(
            icon: "star",
            description: "Hold Select on a channel in What's On or the Guide and choose Add to Favorites."
        ),
        "liveTVSuggestions": SettingDescriptor(
            icon: "sparkles",
            description: "Adds a For You row to What's On with channels picked from what you watch. It learns on this Apple TV only."
        ),
        "keepPlayingInGuide": SettingDescriptor(
            icon: "pip",
            description: "When you back out of a channel, it keeps playing in a corner of the Guide or What's On. Select it to go back to full screen."
        ),
        "confirmExitMultiview": SettingDescriptor(
            icon: "rectangle.split.2x2",
            description: "Asks before closing multiview (several channels on screen at once), so one press can't stop them all."
        ),

        // MARK: Storage
        "cache": SettingDescriptor(
            icon: "internaldrive",
            description: "Reload your libraries, or clear the pictures and info Rivulet saves to load faster."
        ),
        "iCloudSync": SettingDescriptor(
            icon: "icloud",
            description: "Keeps your settings, servers and Live TV sources the same on every Apple device using your Apple Account. Watch progress stays on your servers."
        ),
        "forceRefresh": SettingDescriptor(
            icon: "arrow.clockwise",
            description: "Forgets saved library info and loads everything again from your servers. Saved pictures are kept."
        ),
        "clearAllCache": SettingDescriptor(
            icon: "trash",
            description: "Deletes all saved pictures and library info. They download again as you browse."
        ),

        // MARK: Servers
        "plexServer": SettingDescriptor(
            icon: "server.rack",
            description: "Sign in to Plex and choose which of your Plex servers to use."
        ),
        "plexServerOption": SettingDescriptor(
            icon: "server.rack",
            description: "See this server's details and turn it on or off. A server shared with you shows its owner."
        ),
        "plexServerEnabled": SettingDescriptor(
            icon: "power",
            description: "Off: removes this server's libraries, Home rows, Continue Watching and Live TV from Rivulet. You stay signed in."
        ),
        "plexServerLiveTV": SettingDescriptor(
            icon: "tv.and.mediabox",
            description: "Off: hides this server's channels from Live TV. Its libraries stay."
        ),
        "jellyfinLiveTV": SettingDescriptor(
            icon: "tv.and.mediabox",
            description: "Off: hides this server's channels from Live TV. Its libraries stay."
        ),
        "embyLiveTV": SettingDescriptor(
            icon: "tv.and.mediabox",
            description: "Off: hides this server's channels from Live TV. Its libraries stay."
        ),
        "src_showInLiveTV": SettingDescriptor(
            icon: "tv.and.mediabox",
            description: "Off: hides this server's channels from Live TV. Its libraries stay."
        ),
        "plexServerRefresh": SettingDescriptor(
            icon: "arrow.clockwise",
            description: "Checks this server's latest status with Plex."
        ),
        "plexServersLoading": SettingDescriptor(
            icon: "server.rack",
            description: "Finding the servers on your Plex account."
        ),
        "plexServersRetry": SettingDescriptor(
            icon: "arrow.clockwise",
            description: "Plex didn't send your servers. Check your internet connection, then select to try again."
        ),
        "signOut": SettingDescriptor(
            icon: "rectangle.portrait.and.arrow.right",
            description: "Signs out of your Plex account. All its servers leave Rivulet until you sign in again."
        ),
        "jellyfinServer": SettingDescriptor(
            icon: "server.rack",
            description: "Sign in to your Jellyfin server."
        ),
        "jellyfinServerInfo": SettingDescriptor(
            icon: "server.rack",
            description: "The Jellyfin server you're signed in to."
        ),
        "jellyfinUserInfo": SettingDescriptor(
            icon: "person",
            description: "The Jellyfin user you're signed in as."
        ),
        "jellyfinURL": SettingDescriptor(
            icon: "globe",
            description: "Your Jellyfin server's address with its port, like http://192.168.1.100:8096."
        ),
        "jellyfinUsername": SettingDescriptor(
            icon: "person",
            description: "Your Jellyfin username."
        ),
        "jellyfinPassword": SettingDescriptor(
            icon: "key",
            description: "Used once to sign in. Rivulet keeps a sign-in key from Jellyfin, not your password."
        ),
        "jellyfinSignIn": SettingDescriptor(
            icon: "link",
            description: "Checks the server and signs in."
        ),
        "jellyfinQuickConnect": SettingDescriptor(
            icon: "qrcode",
            description: "Sign in without typing a password: approve a code on a device already signed in to Jellyfin. Quick Connect must be on in the server's settings."
        ),
        "jellyfinRefresh": SettingDescriptor(
            icon: "arrow.clockwise",
            description: "Reloads this server's libraries and Home rows now."
        ),
        "jellyfinSignOut": SettingDescriptor(
            icon: "rectangle.portrait.and.arrow.right",
            description: "Signs out of this Jellyfin server and forgets its sign-in."
        ),
        "embyServer": SettingDescriptor(
            icon: "server.rack",
            description: "Sign in to your \(embyName) server."
        ),
        "embyServerInfo": SettingDescriptor(
            icon: "server.rack",
            description: "The \(embyName) server you're signed in to."
        ),
        "embyUserInfo": SettingDescriptor(
            icon: "person",
            description: "The \(embyName) user you're signed in as."
        ),
        "embyURL": SettingDescriptor(
            icon: "globe",
            description: "Your \(embyName) server's address with its port, like http://192.168.1.100:8096."
        ),
        "embyUsername": SettingDescriptor(
            icon: "person",
            description: "Your \(embyName) username."
        ),
        "embyPassword": SettingDescriptor(
            icon: "key",
            description: "Used once to sign in. Rivulet keeps a sign-in key from \(embyName), not your password. Leave it empty if you have none."
        ),
        "embySignIn": SettingDescriptor(
            icon: "link",
            description: "Checks the server and signs in."
        ),
        "embyRefresh": SettingDescriptor(
            icon: "arrow.clockwise",
            description: "Reloads this server's libraries and Home rows now."
        ),
        "embySignOut": SettingDescriptor(
            icon: "rectangle.portrait.and.arrow.right",
            description: "Signs out of this \(embyName) server and forgets its sign-in."
        ),
        "connectPlex": SettingDescriptor(
            icon: "link",
            description: "Sign in to Plex to watch your libraries."
        ),
        "profilePickerOnLaunch": SettingDescriptor(
            icon: "person.2.circle",
            description: "Asks who's watching (your Plex profiles) when Rivulet opens, and when you return after more than 30 seconds away."
        ),
        "liveTVSources": SettingDescriptor(
            icon: "tv.and.mediabox",
            description: "Add or remove where your channels come from: your Plex server's tuner, an IPTV provider, or your own server. Rivulet has no channels of its own."
        ),
        "plexLiveTVSource": SettingDescriptor(
            icon: "play.rectangle.fill",
            description: "Your Plex server's TV tuner. Select to see details or remove it."
        ),
        "dispatcharrSource": SettingDescriptor(
            icon: "antenna.radiowaves.left.and.right",
            description: "Channels from your Dispatcharr server. Select to see details or remove it."
        ),
        "m3uSource": SettingDescriptor(
            icon: "list.bullet.rectangle",
            description: "Channels from an M3U playlist. Select to see details or remove it."
        ),
        "addLiveTVSource": SettingDescriptor(
            icon: "plus.circle.fill",
            description: "Connect channels you already have: your Plex server's tuner, an IPTV provider's login or playlist, or a TV server you run."
        ),
        "refreshChannels": SettingDescriptor(
            icon: "arrow.clockwise",
            description: "Reloads this source's channels and TV guide."
        ),
        "removeSource": SettingDescriptor(
            icon: "trash",
            description: "Removes this source and all its channels from Live TV."
        ),
        "addXtream": SettingDescriptor(
            icon: "person.badge.key",
            description: "Sign in with the server, username and password your IPTV provider gave you (an Xtream Codes login)."
        ),
        "xtreamServerField": SettingDescriptor(
            icon: "globe",
            description: "Your provider's server address with its port, like http://provider.example:8080. A single link with your login in it also works."
        ),
        "xtreamUsernameField": SettingDescriptor(
            icon: "person",
            description: "The username your provider gave you."
        ),
        "xtreamPasswordField": SettingDescriptor(
            icon: "key",
            description: "The password your provider gave you. Rivulet stores it securely in the Keychain."
        ),
        "addDispatcharr": SettingDescriptor(
            icon: "antenna.radiowaves.left.and.right",
            description: "Your Dispatcharr server. Rivulet loads its channels and guide, and can record through it if you sign in."
        ),
        "addTvheadend": SettingDescriptor(
            icon: "tv",
            description: "Your Tvheadend server. Rivulet loads its channels and guide, and can record through it if you sign in."
        ),
        "addThreadfin": SettingDescriptor(
            icon: "server.rack",
            description: "Your Threadfin server. Rivulet loads its channels and guide from its address."
        ),
        "tvhServerField": SettingDescriptor(
            icon: "globe",
            description: "Your Tvheadend server's address with its port. Tvheadend uses 9981 unless you changed it."
        ),
        "tvhUsernameField": SettingDescriptor(
            icon: "person",
            description: "A Tvheadend user. Needed if your server asks for a login, or to record. Leave it empty to just watch."
        ),
        "tvhPasswordField": SettingDescriptor(
            icon: "key",
            description: "That user's password. Rivulet stores it securely in the Keychain."
        ),
        "threadfinServerField": SettingDescriptor(
            icon: "globe",
            description: "Your Threadfin server's address with its port. Threadfin uses 34400 unless you changed it."
        ),
        "addPlaylistURL": SettingDescriptor(
            icon: "list.bullet.rectangle",
            description: "A playlist link (M3U) from your IPTV provider, plus an optional TV guide link. Rivulet has no channels of its own."
        ),
        "serverURL": SettingDescriptor(
            icon: "globe",
            description: "Your Dispatcharr server's address with its port. Dispatcharr uses 9191 unless you changed it."
        ),
        "displayNameField": SettingDescriptor(
            icon: "textformat",
            description: "Optional. The name this source shows in Live TV."
        ),
        "usernameField": SettingDescriptor(
            icon: "person",
            description: "Dispatcharr only. Needed to record from the guide. Leave it empty to just watch."
        ),
        "passwordField": SettingDescriptor(
            icon: "key",
            description: "Used once to get your Dispatcharr API key. Rivulet keeps the key, not the password."
        ),
        "channelProfileField": SettingDescriptor(
            icon: "line.3.horizontal.decrease.circle",
            description: "Dispatcharr only. A channel profile name, to load just those channels. Leave it empty for all channels."
        ),
        "m3uURLField": SettingDescriptor(
            icon: "list.bullet.rectangle",
            description: "The playlist link your IPTV provider gave you, like http://provider.example/playlist.m3u."
        ),
        "epgURLField": SettingDescriptor(
            icon: "calendar",
            description: "Optional. A TV guide link (XMLTV) from the same provider, so channels show what's on. Leave it empty if the playlist includes one."
        ),
        "addSourceConfirm": SettingDescriptor(
            icon: "plus.circle.fill",
            description: "Checks the connection and adds the source. If it fails, Rivulet tells you why."
        ),

        // MARK: About
        "changelog": SettingDescriptor(
            icon: "list.bullet.rectangle",
            description: "What changed in each version of Rivulet."
        ),
        "licensesLegal": SettingDescriptor(
            icon: "doc.text.fill",
            description: "Rivulet's license and the open-source software it uses, such as FFmpeg (LGPL), libdovi and Sentry."
        ),
        "inputDiagnostics": SettingDescriptor(
            icon: "dot.radiowaves.left.and.right",
            description: "Shows each remote press on screen: which button, how long it was held and which remote sent it. For fixing remote problems."
        ),
        "inputTest": SettingDescriptor(
            icon: "checklist",
            description: "Asks you to press a few buttons and records what your remote sent, to help report a remote problem. Nothing about what you watch is included."
        ),

        "sendDiagnostics": SettingDescriptor(
            icon: "stethoscope",
            description: "Sends Rivulet's setup and recent logs to the developer and gives you a code to quote in your report. No titles, servers, addresses or passwords."
        ),

        // MARK: Privacy
        "outsideDeveloper": SettingDescriptor(
            icon: "server.rack",
            description: "Extra ratings, logos, Discover, trivia and scores from the original developer's servers, which see each title you open. This copy can't use them; leave off."
        ),
        "outsidePlexAdvisory": SettingDescriptor(
            icon: "hand.raised",
            description: "Asks Plex's online service for a title's full age rating details, which tells Plex what you opened. Off: only what your own server has."
        ),
        "outsidePlexPeople": SettingDescriptor(
            icon: "person.crop.circle",
            description: "Asks Plex's online service for an actor's biography and best-known titles when you open their page. Off: only what your own server has."
        ),

        // MARK: Content Filtering
        "cat_contentFilter": SettingDescriptor(
            icon: "hand.raised.fill",
            description: "Mutes bad language and skips unwanted scenes while you watch. Your files are not changed."
        ),
        "cf_master": SettingDescriptor(
            icon: "hand.raised.fill",
            description: "Turns the filter on, using the choices below. A player button pauses it for one title. Downloads a 230 MB speech model the first time."
        ),
        "cf_profanity": SettingDescriptor(
            icon: "exclamationmark.bubble.fill",
            description: "Mutes swear words. Choose how strong a word has to be to get muted."
        ),
        "profanityStrength": SettingDescriptor(
            icon: "dial.medium.fill",
            description: "Mild and up mutes the most words. Strong only mutes just the worst ones."
        ),
        "cf_blasphemy": SettingDescriptor(
            icon: "hands.clap.fill",
            description: "Mutes religious names used as swearing, like \"oh my god\". The word \"god\" on its own is never muted."
        ),
        "cf_slur": SettingDescriptor(
            icon: "person.fill.xmark",
            description: "Mutes racist, homophobic and other slurs."
        ),
        "cf_sexualLanguage": SettingDescriptor(
            icon: "heart.slash.fill",
            description: "Mutes crude and sexual language."
        ),
        "cf_customWords": SettingDescriptor(
            icon: "text.badge.plus",
            description: "Your own words or phrases to mute, like \"shut up\". Only whole words match, never part of a longer word."
        ),
        "cfw_add": SettingDescriptor(
            icon: "plus.circle.fill",
            description: "Type a word or short phrase to mute. Capital letters and punctuation don't matter."
        ),
        "customWordRow": SettingDescriptor(
            icon: "text.badge.minus",
            description: "Select to stop muting this word."
        ),
        "cf_violence": SettingDescriptor(
            icon: "burst.fill",
            description: "Skips violent and gory scenes. Needs a scene list: see Filter List URL below."
        ),
        "cf_sexNudity": SettingDescriptor(
            icon: "eye.slash.fill",
            description: "Skips scenes with sex or nudity. Needs a scene list: see Filter List URL below."
        ),
        "cf_frightening": SettingDescriptor(
            icon: "theatermasks.fill",
            description: "Skips frightening or intense scenes. Needs a scene list: see Filter List URL below."
        ),
        "cf_substances": SettingDescriptor(
            icon: "pills.fill",
            description: "Skips scenes with drugs, alcohol or smoking. Needs a scene list: see Filter List URL below."
        ),
        "cf_sourceURL": SettingDescriptor(
            icon: "link",
            description: "Needed to skip scenes: a folder or web address with scene lists (MCF or EDL files) for your titles, such as from moviecontentfilter.com."
        ),
    ]

    // MARK: - Page Descriptors

    /// A group's own panel icon on pages whose icon follows focus between groups,
    /// keyed by the group's header id. Nil keeps the page icon.
    static func sectionIcon(for page: SettingsPage, section: String?) -> String? {
        guard page == .appearance else { return nil }
        switch section {
        case "hdr_Home": return "house.fill"
        case "hdr_Library": return "books.vertical.fill"
        case "hdr_Movie & Show Pages": return "star.leadinghalf.filled"
        case "hdr_Live TV": return "tv.fill"
        case "hdr_Extras": return "sparkles"
        default: return nil
        }
    }

    /// Icon and title for each settings page (shown in left panel header).
    /// `UIColor` rather than SwiftUI `Color`: the only consumer is the UIKit
    /// left panel, and vending a `Color` forced it to import SwiftUI just to
    /// call `UIColor(_:)`. These are the same system colors either way.
    static func pageInfo(for page: SettingsPage) -> (icon: String, color: UIColor) {
        switch page {
        case .root: return ("gearshape.fill", .systemGray)
        case .appearance: return ("paintbrush.fill", .systemPurple)
        case .playback: return ("play.fill", .systemBlue)
        case .audioSubtitles: return ("captions.bubble", .systemYellow)
        case .pictureSound: return ("4k.tv", .systemIndigo)
        case .skippingAutoplay: return ("forward.end.alt", .systemPurple)
        case .qualityFiltering: return ("slider.horizontal.3", .systemBlue)
        case .music: return ("music.note", .systemPink)
        case .liveTV: return ("tv.fill", .systemGreen)
        case .photos: return ("photo.on.rectangle", .systemYellow)
        case .servers: return ("server.rack", .systemOrange)
        case .about: return ("info.circle.fill", .systemGray)
        case .plex: return ("server.rack", .systemOrange)
        case .plexServerDetail: return ("server.rack", .systemOrange)
        case .jellyfin: return ("server.rack", .systemPurple)
        case .emby: return ("server.rack", .systemGreen)
        case .iptv: return ("tv.and.mediabox", .systemBlue)
        case .libraries: return ("sidebar.squares.left", .systemPurple)
        case .homeRows: return ("rectangle.grid.1x2", .systemTeal)
        case .cache: return ("internaldrive", .systemGray)
        case .appIconPicker: return ("app.badge", .systemPurple)
        case .homeHeroPicker: return ("sparkles.rectangle.stack", .systemPurple)
        case .detailRatingPicker: return ("star.leadinghalf.filled", .systemYellow)
        case .autoplayCountdownPicker: return ("forward.end.alt", .systemPurple)
        case .skipIntervalPicker: return ("forward.fill", .systemBlue)
        case .skipBackIntervalPicker: return ("backward.fill", .systemBlue)
        case .heightSpeakersPicker: return ("hifispeaker.2", .systemCyan)
        case .dolbyVisionPicker: return ("4k.tv", .systemIndigo)
        case .subtitleModePicker: return ("captions.bubble", .systemYellow)
        case .subtitleFontPicker: return ("textformat", .systemYellow)
        case .subtitleSizePicker: return ("textformat.size", .systemYellow)
        case .autoplayLimitPicker: return ("moon.zzz", .systemPurple)
        case .homeQualityPicker: return ("house.fill", .systemBlue)
        case .awayQualityPicker: return ("antenna.radiowaves.left.and.right", .systemBlue)
        case .audioLanguagePicker: return ("waveform", .systemCyan)
        case .subtitleLanguagePicker: return ("captions.bubble", .systemYellow)
        case .contentFilter: return ("hand.raised.fill", .systemOrange)
        case .contentFilterStrength: return ("dial.medium.fill", .systemOrange)
        case .contentFilterWords: return ("text.badge.plus", .systemOrange)
        case .liveTVSourceDetail: return ("tv.and.mediabox", .systemBlue)
        case .liveTVFavorites: return ("star.fill", .systemYellow)
        case .addLiveTVSource: return ("plus.circle.fill", .systemBlue)
        case .addXtream: return ("person.badge.key.fill", .systemIndigo)
        case .addDispatcharr: return ("antenna.radiowaves.left.and.right", .systemBlue)
        case .addTvheadend: return ("tv", .systemBlue)
        case .addThreadfin: return ("server.rack", .systemBlue)
        case .addPlaylistURL: return ("list.bullet.rectangle", .systemGreen)
        }
    }
}
