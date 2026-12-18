pluginManagement {
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "ThisFrameAndroid"

include(":app-mobile")
include(":app-tv")
include(":app-shared")

include(":core:model")
include(":core:domain")
include(":core:network")
include(":core:design-system")

include(":data:jellyfin")
include(":data:local")

include(":playback:api")
include(":playback:media3")

include(":feature:auth")
include(":feature:home")
include(":feature:library")
include(":feature:detail")
include(":feature:search")
include(":feature:saved")
include(":feature:player")
include(":feature:settings")
