#!/usr/bin/env python3
"""Generate FrameIt.xcodeproj/project.pbxproj from source files."""

import os
import uuid
import shutil

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
SOURCE_DIR = os.path.join(SCRIPT_DIR, "FrameIt")
XCODEPROJ_DIR = os.path.join(SCRIPT_DIR, "FrameIt.xcodeproj")
# Paths in pbxproj are relative to the project root (SCRIPT_DIR), not SOURCE_DIR
PROJECT_ROOT = SCRIPT_DIR


def make_uuid():
    return uuid.uuid4().hex[:24].upper()


def collect_swift_files(base_dir):
    """Collect all .swift and .plist files with their relative paths."""
    files = []
    for root, dirs, filenames in os.walk(base_dir):
        # Skip hidden directories
        dirs[:] = [d for d in dirs if not d.startswith('.')]
        for filename in sorted(filenames):
            if filename.endswith(('.swift', '.plist')):
                full_path = os.path.join(root, filename)
                rel_path = os.path.relpath(full_path, base_dir)
                files.append((filename, rel_path, full_path))
    return files


def generate_project():
    # UUIDs for structural elements
    PROJECT_UUID = make_uuid()
    TARGET_UUID = make_uuid()
    CONFIG_LIST_PROJECT_UUID = make_uuid()
    CONFIG_LIST_TARGET_UUID = make_uuid()
    DEBUG_CONFIG_UUID = make_uuid()
    RELEASE_CONFIG_UUID = make_uuid()
    TARGET_DEBUG_CONFIG_UUID = make_uuid()
    TARGET_RELEASE_CONFIG_UUID = make_uuid()
    SOURCES_PHASE_UUID = make_uuid()
    FRAMEWORKS_PHASE_UUID = make_uuid()
    RESOURCES_PHASE_UUID = make_uuid()
    MAIN_GROUP_UUID = make_uuid()
    PRODUCTS_GROUP_UUID = make_uuid()
    FRAMEWORK_FILES_GROUP_UUID = make_uuid()
    APP_PRODUCT_UUID = make_uuid()

    # Collect source files
    files = collect_swift_files(SOURCE_DIR)

    # Detect .xcassets directories (asset catalogs)
    asset_catalogs = []
    for entry in sorted(os.listdir(SOURCE_DIR)):
        if entry.endswith(".xcassets"):
            asset_catalogs.append({
                "name": entry,
                "ref_uuid": make_uuid(),
                "build_uuid": make_uuid(),
                "rel_path": f"FrameIt/{entry}",
            })

    # Generate UUIDs per file
    file_refs = {}    # filename -> (ref_uuid, build_uuid, rel_path)
    for name, rel, full in files:
        # rel is relative to SOURCE_DIR; make path relative to PROJECT_ROOT
        proj_rel = os.path.join("FrameIt", rel)
        file_refs[rel] = {
            "name": name,
            "ref_uuid": make_uuid(),
            "build_uuid": make_uuid(),
            "rel_path": proj_rel,   # used in pbxproj path (relative to project root)
            "group_rel": rel,       # used for group hierarchy (relative to SOURCE_DIR)
            "full_path": full,
        }

    # Sort for reproducibility
    sorted_refs = sorted(file_refs.values(), key=lambda x: x["group_rel"])

    # Separate swift files from plists
    swift_files = [f for f in sorted_refs if f["name"].endswith(".swift")]
    plist_files = [f for f in sorted_refs if f["name"].endswith(".plist")]

    # ---- Build PBXBuildFile section (only swift files) ----
    pbx_build_file = ""
    for f in swift_files:
        pbx_build_file += f'\t\t{f["build_uuid"]} /* {f["name"]} in Sources */ = {{isa = PBXBuildFile; fileRef = {f["ref_uuid"]} /* {f["name"]} */; }};\n'

    # ---- Build PBXFileReference section ----
    pbx_file_refs = ""
    for f in sorted_refs:
        if f["name"].endswith(".swift"):
            last_type = "sourcecode.swift"
            file_enc = "fileEncoding = 4; "
        else:
            last_type = "text.xml.plist"
            file_enc = ""
        # Use path relative to project root so xcodebuild finds the file
        pbx_file_refs += f'\t\t{f["ref_uuid"]} /* {f["name"]} */ = {{isa = PBXFileReference; {file_enc}lastKnownFileType = {last_type}; name = "{f["name"]}"; path = "{f["rel_path"]}"; sourceTree = "<group>"; }};\n'

    # Asset catalogs
    for ac in asset_catalogs:
        pbx_file_refs += f'\t\t{ac["ref_uuid"]} /* {ac["name"]} */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = "{ac["rel_path"]}"; sourceTree = "<group>"; }};\n'

    # Product file ref
    pbx_file_refs += f'\t\t{APP_PRODUCT_UUID} /* FrameIt.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = FrameIt.app; sourceTree = BUILT_PRODUCTS_DIR; }};\n'

    # ---- Build group structure ----
    # Organize files by directory (using group_rel = path relative to SOURCE_DIR)
    dir_groups = {}  # subdir -> [file_refs]
    root_files = []

    for f in sorted_refs:
        parts = f["group_rel"].split(os.sep)
        if len(parts) == 1:
            root_files.append(f)
        elif len(parts) == 2:
            subdir = parts[0]
            if subdir not in dir_groups:
                dir_groups[subdir] = []
            dir_groups[subdir].append(f)
        else:
            # Nested: Views/Panels/...
            subdir = os.path.join(parts[0], parts[1])
            if subdir not in dir_groups:
                dir_groups[subdir] = []
            dir_groups[subdir].append(f)

    # Generate group UUIDs
    group_uuids = {}
    for subdir in dir_groups:
        group_uuids[subdir] = make_uuid()

    # Main group children
    main_group_children = [PRODUCTS_GROUP_UUID]
    for subdir in sorted(dir_groups.keys()):
        # Only top-level groups in main
        if os.sep not in subdir or subdir.count(os.sep) == 0:
            main_group_children.append(group_uuids[subdir])
    for f in root_files:
        main_group_children.append(f["ref_uuid"])

    # Handle nested groups (Views/Panels)
    top_groups = {}
    for subdir, flist in dir_groups.items():
        parts = subdir.split(os.sep)
        if len(parts) == 1:
            if subdir not in top_groups:
                top_groups[subdir] = {"files": flist, "subgroups": []}
        else:
            parent = parts[0]
            if parent not in top_groups:
                top_groups[parent] = {"files": [], "subgroups": []}
            top_groups[parent]["subgroups"].append(subdir)
            # Add to main_group_children only if parent is there
            if group_uuids.get(parent) in main_group_children:
                pass  # already added
            elif group_uuids.get(parent):
                main_group_children.append(group_uuids[parent])

    # ---- Build PBXGroup section ----
    pbx_groups = ""

    # Main group
    children_str = "\n".join(f"\t\t\t\t{uuid}," for uuid in main_group_children)
    pbx_groups += f"""\t\t{MAIN_GROUP_UUID} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{children_str}
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};\n"""

    # Products group
    pbx_groups += f"""\t\t{PRODUCTS_GROUP_UUID} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{APP_PRODUCT_UUID} /* FrameIt.app */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};\n"""

    # Subdirectory groups
    for subdir, ginfo in top_groups.items():
        group_uuid = group_uuids[subdir]
        children = [f["ref_uuid"] for f in ginfo["files"]]
        children += [group_uuids[sg] for sg in ginfo.get("subgroups", []) if sg in group_uuids]
        children_str = "\n".join(f"\t\t\t\t{u}," for u in children)
        dirname = os.path.basename(subdir)
        pbx_groups += f"""\t\t{group_uuid} /* {dirname} */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{children_str}
\t\t\t);
\t\t\tname = "{dirname}";
\t\t\tsourceTree = "<group>";
\t\t}};\n"""

    # Nested groups (e.g. Views/Panels)
    for subdir in dir_groups:
        if os.sep in subdir:
            group_uuid = group_uuids[subdir]
            children = [f["ref_uuid"] for f in dir_groups[subdir]]
            children_str = "\n".join(f"\t\t\t\t{u}," for u in children)
            dirname = os.path.basename(subdir)
            pbx_groups += f"""\t\t{group_uuid} /* {dirname} */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{children_str}
\t\t\t);
\t\t\tname = "{dirname}";
\t\t\tsourceTree = "<group>";
\t\t}};\n"""

    # ---- Sources build phase ----
    source_items = "\n".join(f"\t\t\t\t{f['build_uuid']} /* {f['name']} in Sources */," for f in swift_files)
    pbx_sources_phase = f"""\t\t{SOURCES_PHASE_UUID} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{source_items}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};\n"""

    pbx_frameworks_phase = f"""\t\t{FRAMEWORKS_PHASE_UUID} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};\n"""

    resource_items = "\n".join(
        f'\t\t\t\t{ac["build_uuid"]} /* {ac["name"]} in Resources */,'
        for ac in asset_catalogs
    )
    pbx_resources_phase = f"""\t\t{RESOURCES_PHASE_UUID} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{resource_items}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};\n"""
    # Also emit the PBXBuildFile entries for resources
    pbx_resource_build_files = ""
    for ac in asset_catalogs:
        pbx_resource_build_files += f'\t\t{ac["build_uuid"]} /* {ac["name"]} in Resources */ = {{isa = PBXBuildFile; fileRef = {ac["ref_uuid"]} /* {ac["name"]} */; }};\n'

    # ---- Native target ----
    pbx_native_target = f"""\t\t{TARGET_UUID} /* FrameIt */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {CONFIG_LIST_TARGET_UUID} /* Build configuration list for PBXNativeTarget "FrameIt" */;
\t\t\tbuildPhases = (
\t\t\t\t{SOURCES_PHASE_UUID} /* Sources */,
\t\t\t\t{FRAMEWORKS_PHASE_UUID} /* Frameworks */,
\t\t\t\t{RESOURCES_PHASE_UUID} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = FrameIt;
\t\t\tproductName = FrameIt;
\t\t\tproductReference = {APP_PRODUCT_UUID} /* FrameIt.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};\n"""

    # ---- Project ----
    pbx_project = f"""\t\t{PROJECT_UUID} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastUpgradeCheck = 1600;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{TARGET_UUID} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {CONFIG_LIST_PROJECT_UUID} /* Build configuration list for PBXProject "FrameIt" */;
\t\t\tcompatibilityVersion = "Xcode 15.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {MAIN_GROUP_UUID};
\t\t\tproductsGroup = {PRODUCTS_GROUP_UUID} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{TARGET_UUID} /* FrameIt */,
\t\t\t);
\t\t}};\n"""

    # ---- Build configurations ----
    def base_settings(target=False):
        common = """ALWAYS_SEARCH_USER_PATHS = NO;
\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
\t\t\tCLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\tCLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\tCLANG_WARN_COMMA = YES;
\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\tCLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
\t\t\tCLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\tCLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
\t\t\tCLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
\t\t\tCLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
\t\t\tCLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
\t\t\tCLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
\t\t\tCLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
\t\t\tCLANG_WARN_STRICT_PROTOTYPES = YES;
\t\t\tCLANG_WARN_SUSPICIOUS_MOVE = YES;
\t\t\tCLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\tCLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\tENABLE_TESTABILITY = YES;
\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (\n\t\t\t\t"DEBUG=1",\n\t\t\t\t"$(inherited)",\n\t\t\t);
\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;
\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\tMACOSX_DEPLOYMENT_TARGET = 14.0;
\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\tMTL_FAST_MATH = YES;
\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\tSDKROOT = macosx;
\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";"""
        if target:
            return common + """
\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\tCODE_SIGN_IDENTITY = "-";
\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\tCOMBINE_HIDPI_IMAGES = YES;
\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\tINFOPLIST_FILE = FrameIt/Info.plist;
\t\t\tMARKETING_VERSION = 1.0;
\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.frameit.app;
\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\tSWIFT_VERSION = 5.0;"""
        return common

    def release_settings(target=False):
        common = """ALWAYS_SEARCH_USER_PATHS = NO;
\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
\t\t\tCLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\tCLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\tCLANG_WARN_COMMA = YES;
\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\tCLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
\t\t\tCLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\tCLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
\t\t\tCLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
\t\t\tCLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
\t\t\tCLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
\t\t\tCLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
\t\t\tCLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
\t\t\tCLANG_WARN_STRICT_PROTOTYPES = YES;
\t\t\tCLANG_WARN_SUSPICIOUS_MOVE = YES;
\t\t\tCLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\tCLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;
\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\tMACOSX_DEPLOYMENT_TARGET = 14.0;
\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\tMTL_FAST_MATH = YES;
\t\t\tSDKROOT = macosx;
\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";"""
        if target:
            return common + """
\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\tCODE_SIGN_IDENTITY = "-";
\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\tCOMBINE_HIDPI_IMAGES = YES;
\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\tINFOPLIST_FILE = FrameIt/Info.plist;
\t\t\tMARKETING_VERSION = 1.0;
\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.frameit.app;
\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\tSWIFT_VERSION = 5.0;"""
        return common

    xcbuild_configs = f"""\t\t{DEBUG_CONFIG_UUID} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\t{base_settings()}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{RELEASE_CONFIG_UUID} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\t{release_settings()}
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{TARGET_DEBUG_CONFIG_UUID} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\t{base_settings(target=True)}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{TARGET_RELEASE_CONFIG_UUID} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\t{release_settings(target=True)}
\t\t\t}};
\t\t\tname = Release;
\t\t}};\n"""

    xc_config_lists = f"""\t\t{CONFIG_LIST_PROJECT_UUID} /* Build configuration list for PBXProject "FrameIt" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{DEBUG_CONFIG_UUID} /* Debug */,
\t\t\t\t{RELEASE_CONFIG_UUID} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{CONFIG_LIST_TARGET_UUID} /* Build configuration list for PBXNativeTarget "FrameIt" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{TARGET_DEBUG_CONFIG_UUID} /* Debug */,
\t\t\t\t{TARGET_RELEASE_CONFIG_UUID} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};\n"""

    # ---- Assemble the full pbxproj ----
    pbxproj = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 77;
\tobjects = {{

/* Begin PBXBuildFile section */
{pbx_build_file}{pbx_resource_build_files}/* End PBXBuildFile section */

/* Begin PBXFileReference section */
{pbx_file_refs}/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
{pbx_frameworks_phase}/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
{pbx_groups}/* End PBXGroup section */

/* Begin PBXNativeTarget section */
{pbx_native_target}/* End PBXNativeTarget section */

/* Begin PBXProject section */
{pbx_project}/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
{pbx_resources_phase}/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
{pbx_sources_phase}/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
{xcbuild_configs}/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
{xc_config_lists}/* End XCConfigurationList section */

\t}};
\trootObject = {PROJECT_UUID} /* Project object */;
}}
"""

    # Write the project file
    os.makedirs(XCODEPROJ_DIR, exist_ok=True)
    pbxproj_path = os.path.join(XCODEPROJ_DIR, "project.pbxproj")
    with open(pbxproj_path, "w") as f:
        f.write(pbxproj)

    print(f"✅ Generated {pbxproj_path}")
    print(f"   - {len(swift_files)} Swift source files")
    print(f"   - {len(plist_files)} plist files")
    print(f"   Files included:")
    for f in sorted_refs:
        print(f"     {f['rel_path']}")

    return pbxproj_path


if __name__ == "__main__":
    generate_project()
