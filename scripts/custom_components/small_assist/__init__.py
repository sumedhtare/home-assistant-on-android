"""Gives small local AI models a short list of Assist tools, so they have less text to read for every question."""
from dataclasses import replace

from homeassistant.core import HomeAssistant
from homeassistant.helpers import config_validation as cv, llm

DOMAIN = "small_assist"
CONFIG_SCHEMA = cv.empty_config_schema(DOMAIN)

# The only tools the model is offered. Add or remove names to suit your home.
KEEP = ("HassTurnOn", "HassTurnOff", "HassLightSet", "HassSetVolume", "HassListAddItem")


class SmallAssistAPI(llm.API):
    """The normal Assist API with only the KEEP tools."""

    async def async_get_api_instance(self, llm_context: llm.LLMContext) -> llm.APIInstance:
        full = await llm.async_get_api(self.hass, "assist", llm_context)
        tools = [t for t in full.tools if t.name.rsplit("__", 1)[-1] in KEEP]
        return replace(full, api=self, tools=tools)


async def async_setup(hass: HomeAssistant, config) -> bool:
    llm.async_register_api(hass, SmallAssistAPI(hass=hass, id=DOMAIN, name="Device control (small)"))
    return True
