async function main() {

    // Obtener la cuenta que realizara el despliegue
    const [deployer] = await ethers.getSigners();

    console.log("Desplegando contrato con:", deployer.address);

    // Obtener la fabrica del contrato
    const Contrato = await ethers.getContractFactory(
        "RegistroCredencialesAcademicas"
    );

    // Desplegar el contrato
    const contrato = await Contrato.deploy();

    // Esperar confirmacion
    await contrato.waitForDeployment();

    const direccion = await contrato.getAddress();

    console.log("Contrato desplegado correctamente");
    console.log("Direccion del contrato:", direccion);
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});