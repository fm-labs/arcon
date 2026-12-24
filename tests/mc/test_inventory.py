"""arcon's configuration of inventorydb, and the item types that ship with arcon."""

from pathlib import Path

import pytest

from inventorydb.registry import InventoryRegistry, build_inventory_registry, get_inventory_registry
from inventorydb.settings import InventorySettings, get_inventory_settings
from inventorydb.storage import get_inventory_storage_instance
from arcon import config
from arcon.inventory import inventory_settings


def test_settings():
    assert inventory_settings() == InventorySettings(
        storage_type="directory",
        storage_dir=f"{config.ARCON_HOME}/inventory",
        item_packages=("arcon.inventory.item",),
        plugin_packages=("arcon.plugin",),
        plugin_subpackage="inventory",
        entry_point_group="arcon.inventory_types",
        user_dir=f"{config.ARCON_CONFIG_DIR}/inventory",
        user_code=False,
        user_module_package="arcon_user_inventory",
        overrides_file=f"{config.ARCON_CONFIG_DIR}/inventory.toml",
    )


def test_settings_follow_config(monkeypatch):
    monkeypatch.setattr(config, "INVENTORY_STORAGE", "sqlite")
    monkeypatch.setattr(config, "INVENTORY_USER_CODE", True)
    settings = inventory_settings()
    assert settings.storage_type == "sqlite"
    assert settings.user_code is True


def test_tests_run_with_arcon_settings():
    # conftest calls setup_inventory(), like the server and CLI do
    assert get_inventory_settings() == inventory_settings()


def test_shared_storage_is_in_data_dir():
    storage = get_inventory_storage_instance()
    storage.write("variable", {"id": "v1"})
    try:
        assert (Path(config.ARCON_HOME) / "inventory" / "variable" / "v1.json").exists()
    finally:
        storage.delete("variable", "v1")


def test_shared_registry_has_arcon_types():
    assert "app-stack" in get_inventory_registry()


class TestShippedTypes:
    """The item types that ship with arcon: core types and the types of the built-in plugins."""

    @pytest.fixture
    def reg(self) -> InventoryRegistry:
        return build_inventory_registry(inventory_settings())

    def test_types(self, reg):
        assert [t.name for t in reg.types()] == [
            "app-stack",
            "app-template",
            "configuration",
            "container-node",
            "container-registry",
            "secret",
            "ssh-key",
            "variable",
        ]

    def test_load_without_warnings(self, reg):
        assert reg.warnings == []

    @pytest.mark.parametrize(
        "name, source",
        [
            ("configuration", "arcon.inventory.item.configuration"),
            ("ssh-key", "arcon.inventory.item.ssh_key"),
            ("app-stack", "arcon.plugin.apps.inventory.app_stack"),
            ("app-template", "arcon.plugin.apps.inventory.app_template"),
            ("container-node", "arcon.plugin.containers.inventory.container_node"),
            ("container-registry", "arcon.plugin.containers.inventory.container_registry"),
        ],
    )
    def test_sources(self, reg, name, source):
        item_type = reg.get(name)
        assert item_type is not None
        assert item_type.source == source

    def test_handlers(self, reg):
        from arcon.inventory.item import ssh_key

        item_type = reg.get("ssh-key")
        assert item_type is not None
        assert item_type.get_handler("actions", "set_content") is ssh_key.actions["set_content"]

    def test_schemas_have_title(self, reg):
        assert all(t.schema.get("title") for t in reg.types())
