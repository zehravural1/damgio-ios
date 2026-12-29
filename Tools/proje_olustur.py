"""Damgio.xcodeproj dosyasını IOS/, DamgioTests/ ve DamgioUITests/ klasörlerinden üretir.
Yeni Swift dosyası ekledikten sonra repo kökünde çalıştır: python Tools/proje_olustur.py"""
import hashlib, os
from pathlib import Path

root = Path(__file__).resolve().parent.parent
objs = []
resources = []
def uid(k): return hashlib.md5(k.encode()).hexdigest()[:24].upper()
def q(s): return '"' + s.replace('"', '\\"') + '"'
def obj(k, body): objs.append(f"\t\t{uid(k)} = {{{body}}};"); return uid(k)
def lst(xs): return "(" + "".join(x + ", " for x in xs) + ")"

def group(path, sources):
    kids = []
    for p in sorted(path.iterdir(), key=lambda p: p.name):
        rel = p.relative_to(root).as_posix()
        if p.suffix == ".xcassets":
            ref = obj("ref" + rel, f"isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {q(p.name)}; sourceTree = \"<group>\"; ")
            resources.append(obj("build" + rel, f"isa = PBXBuildFile; fileRef = {ref}; "))
            kids.append(ref)
        elif p.is_dir():
            kids.append(group(p, sources))
        elif p.suffix == ".swift":
            ref = obj("ref" + rel, f"isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {q(p.name)}; sourceTree = \"<group>\"; ")
            sources.append(obj("build" + rel, f"isa = PBXBuildFile; fileRef = {ref}; "))
            kids.append(ref)
    return obj("grp" + str(path.relative_to(root).as_posix()), f"isa = PBXGroup; children = {lst(kids)}; path = {q(path.name)}; sourceTree = \"<group>\"; ")

def settings(d): return "{" + " ".join(f"{k} = {q(v)};" for k, v in d.items()) + "}"
def configs(k, base, debug={}, release={}):
    ids = [obj(k + n, f"isa = XCBuildConfiguration; buildSettings = {settings({**base, **x})}; name = {n}; ") for n, x in (("Debug", debug), ("Release", release))]
    return obj(k + "list", f"isa = XCConfigurationList; buildConfigurations = {lst(ids)}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; ")

app_src, test_src, unit_src = [], [], []
g_app, g_test = group(root / "IOS", app_src), group(root / "DamgioUITests", test_src)
g_unit = group(root / "DamgioTests", unit_src)
p_app = obj("app", 'isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Damgio.app; sourceTree = BUILT_PRODUCTS_DIR; ')
p_test = obj("test", 'isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = DamgioUITests.xctest; sourceTree = BUILT_PRODUCTS_DIR; ')
p_unit = obj("unit", 'isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = DamgioTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; ')
g_prod = obj("products", f'isa = PBXGroup; children = {lst([p_app, p_test, p_unit])}; name = Products; sourceTree = "<group>"; ')
g_main = obj("main", f'isa = PBXGroup; children = {lst([g_app, g_test, g_unit, g_prod])}; sourceTree = "<group>"; ')

def phases(k, src, res=()):
    return [obj(k + "S", f"isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {lst(src)}; runOnlyForDeploymentPostprocessing = 0; "),
            obj(k + "F", "isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; "),
            obj(k + "R", f"isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = {lst(res)}; runOnlyForDeploymentPostprocessing = 0; ")]

common = {"PRODUCT_NAME": "$(TARGET_NAME)", "SWIFT_VERSION": "5.0", "TARGETED_DEVICE_FAMILY": "1", "CODE_SIGN_STYLE": "Automatic",
          "GENERATE_INFOPLIST_FILE": "YES", "CURRENT_PROJECT_VERSION": "9", "MARKETING_VERSION": "0.9"}
c_app = configs("capp", {**common, "PRODUCT_BUNDLE_IDENTIFIER": "com.zehravural.damgio",
    "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks",
    "INFOPLIST_FILE": "IOS/Info.plist",
    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
    "INFOPLIST_KEY_CFBundleDisplayName": "Damgio",
    "INFOPLIST_KEY_NSCameraUsageDescription": "Müşteri kartındaki QR kodu okumak için kamera kullanılır.",
    "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
    "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
    "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait"})
c_test = configs("ctest", {**common, "PRODUCT_BUNDLE_IDENTIFIER": "com.zehravural.damgio.uitests", "TEST_TARGET_NAME": "Damgio",
    "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @loader_path/Frameworks"})
c_unit = configs("cunit", {**common, "PRODUCT_BUNDLE_IDENTIFIER": "com.zehravural.damgio.tests", "BUNDLE_LOADER": "$(TEST_HOST)",
    "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/Damgio.app/Damgio",
    "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @loader_path/Frameworks"})
c_proj = configs("cproj", {"SDKROOT": "iphoneos", "IPHONEOS_DEPLOYMENT_TARGET": "17.0", "CLANG_ENABLE_MODULES": "YES", "ALWAYS_SEARCH_USER_PATHS": "NO"},
    {"ONLY_ACTIVE_ARCH": "YES", "SWIFT_OPTIMIZATION_LEVEL": "-Onone", "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "ENABLE_TESTABILITY": "YES", "DEBUG_INFORMATION_FORMAT": "dwarf"},
    {"SWIFT_COMPILATION_MODE": "wholemodule", "VALIDATE_PRODUCT": "YES"})

t_app = obj("tapp", f'isa = PBXNativeTarget; buildConfigurationList = {c_app}; buildPhases = {lst(phases("a", app_src, resources))}; buildRules = (); dependencies = (); name = Damgio; productName = Damgio; productReference = {p_app}; productType = "com.apple.product-type.application"; ')
proxy = obj("proxy", f'isa = PBXContainerItemProxy; containerPortal = {uid("project")}; proxyType = 1; remoteGlobalIDString = {t_app}; remoteInfo = Damgio; ')
dep = obj("dep", f"isa = PBXTargetDependency; target = {t_app}; targetProxy = {proxy}; ")
t_test = obj("ttest", f'isa = PBXNativeTarget; buildConfigurationList = {c_test}; buildPhases = {lst(phases("t", test_src))}; buildRules = (); dependencies = {lst([dep])}; name = DamgioUITests; productName = DamgioUITests; productReference = {p_test}; productType = "com.apple.product-type.bundle.ui-testing"; ')
t_unit = obj("tunit", f'isa = PBXNativeTarget; buildConfigurationList = {c_unit}; buildPhases = {lst(phases("u", unit_src))}; buildRules = (); dependencies = {lst([obj("dep2", f"isa = PBXTargetDependency; target = {t_app}; targetProxy = {proxy}; ")])}; name = DamgioTests; productName = DamgioTests; productReference = {p_unit}; productType = "com.apple.product-type.bundle.unit-test"; ')
obj("project", f'isa = PBXProject; attributes = {{LastSwiftUpdateCheck = 1500; LastUpgradeCheck = 1500; TargetAttributes = {{{t_app} = {{CreatedOnToolsVersion = 15.0; }}; {t_test} = {{CreatedOnToolsVersion = 15.0; TestTargetID = {t_app}; }}; {t_unit} = {{CreatedOnToolsVersion = 15.0; TestTargetID = {t_app}; }}; }}; }}; buildConfigurationList = {c_proj}; compatibilityVersion = "Xcode 14.0"; developmentRegion = tr; hasScannedForEncodings = 0; knownRegions = (tr, Base, ); mainGroup = {g_main}; productRefGroup = {g_prod}; projectDirPath = ""; projectRoot = ""; targets = {lst([t_app, t_test, t_unit])}; ')

out = root / "Damgio.xcodeproj"
(out / "xcshareddata/xcschemes").mkdir(parents=True, exist_ok=True)
(out / "project.pbxproj").write_text("// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {};\n\tobjectVersion = 56;\n\tobjects = {\n" + "\n".join(objs) + f"\n\t}};\n\trootObject = {uid('project')};\n}}\n", encoding="utf-8", newline="\n")

def ref(t, name, product): return f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{t}" BuildableName="{product}" BlueprintName="{name}" ReferencedContainer="container:Damgio.xcodeproj"/>'
a, t = ref(t_app, "Damgio", "Damgio.app"), ref(t_test, "DamgioUITests", "DamgioUITests.xctest")
u = ref(t_unit, "DamgioTests", "DamgioTests.xctest")
run = f'<BuildableProductRunnable runnableDebuggingMode="0">{a}</BuildableProductRunnable>'
(out / "xcshareddata/xcschemes/Damgio.xcscheme").write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1500" version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{a}</BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables><TestableReference skipped="NO" parallelizable="NO">{u}</TestableReference><TestableReference skipped="NO" parallelizable="NO">{t}</TestableReference></Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">{run}</LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">{run}</ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''', encoding="utf-8", newline="\n")
print(len(app_src), "uygulama dosyası,", len(test_src) + len(unit_src), "test dosyası")
