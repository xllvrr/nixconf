{ fetchzip, lib }:

fetchzip {
    name = "gtnh-server-2.9.0-rc2";

    url = "https://downloads.gtnewhorizons.com/ServerPacks/betas/GT_New_Horizons_2.9.0-RC-2_Server_Java_17-26.zip";

    hash = lib.fakeHash;

    stripRoot = false;
}
