// Experimental Deep Idle wake test for this Dell.
// The firmware already provides PBTN._PRW for wake through GPE 0x18.
// Register the embedded controller's verified GPE 0x6E as an S0 wake source.
DefinitionBlock ("", "SSDT", 2, "DELL", "PBTNPRW0", 0x00000001)
{
    External (\_SB.PBTN, DeviceObj)

    Scope (\_SB.PBTN)
    {
        Name (PRW0, Package (0x02) { 0x6E, 0x03 })
    }
}
