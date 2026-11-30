// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title Registro descentralizado de certificados academicos
/// @notice Permite emitir, consultar y revocar credenciales verificables.
contract RegistroCredencialesAcademicas {
    address private owner;

    struct Credencial {
        bytes32 hashDestinatario;
        string metadataURI;
        address emisor;
        uint256 fechaEmision;
        bool revocada;
        bool existe;
    }

    mapping(bytes32 => Credencial) private credenciales;
    mapping(address => bool) private emisoresAutorizados;

    event EmisorAutorizado(address indexed emisor, bool autorizado);
    event CredencialEmitida(
        bytes32 indexed idCredencial,
        bytes32 indexed hashDestinatario,
        address indexed emisor,
        string metadataURI,
        uint256 fechaEmision
    );
    event CredencialRevocada(
        bytes32 indexed idCredencial,
        address indexed responsable,
        uint256 fechaRevocacion
    );

    modifier soloPropietario() {
        require(msg.sender == owner, "Solo el propietario puede ejecutar");
        _;
    }

    modifier soloEmisorAutorizado() {
        require(emisoresAutorizados[msg.sender], "Emisor no autorizado");
        _;
    }

    modifier credencialExiste(bytes32 idCredencial) {
        require(credenciales[idCredencial].existe, "La credencial no existe");
        _;
    }

    constructor() {
        owner = msg.sender;
        emisoresAutorizados[msg.sender] = true;
        emit EmisorAutorizado(msg.sender, true);
    }

    /// @notice Autoriza o desautoriza una direccion para emitir credenciales.
    function configurarEmisor(address emisor, bool autorizado)
        external
        soloPropietario
    {
        require(emisor != address(0), "Direccion invalida");
        emisoresAutorizados[emisor] = autorizado;
        emit EmisorAutorizado(emisor, autorizado);
    }

    /// @notice Registra una credencial con identificador unico.
    /// @dev El hash del destinatario y los metadatos no deben contener datos
    /// personales en texto plano. metadataURI puede apuntar a IPFS u otro repositorio.
    function emitirCredencial(
        bytes32 idCredencial,
        bytes32 hashDestinatario,
        string calldata metadataURI
    ) external soloEmisorAutorizado {
        require(idCredencial != bytes32(0), "Identificador invalido");
        require(hashDestinatario != bytes32(0), "Hash de destinatario invalido");
        require(bytes(metadataURI).length > 0, "Metadata URI obligatoria");
        require(!credenciales[idCredencial].existe, "La credencial ya existe");

        credenciales[idCredencial] = Credencial({
            hashDestinatario: hashDestinatario,
            metadataURI: metadataURI,
            emisor: msg.sender,
            fechaEmision: block.timestamp,
            revocada: false,
            existe: true
        });

        emit CredencialEmitida(
            idCredencial,
            hashDestinatario,
            msg.sender,
            metadataURI,
            block.timestamp
        );
    }

    /// @notice Revoca una credencial; puede hacerlo su emisor o el propietario.
    function revocarCredencial(bytes32 idCredencial)
        external
        credencialExiste(idCredencial)
    {
        Credencial storage credencial = credenciales[idCredencial];
        require(
            msg.sender == credencial.emisor || msg.sender == owner,
            "No autorizado para revocar"
        );
        require(!credencial.revocada, "La credencial ya esta revocada");

        credencial.revocada = true;

        emit CredencialRevocada(idCredencial, msg.sender, block.timestamp);
    }

    /// @notice Devuelve los datos publicos necesarios para verificar una credencial.
    function consultarCredencial(bytes32 idCredencial)
        external
        view
        credencialExiste(idCredencial)
        returns (
            bytes32 hashDestinatario,
            string memory metadataURI,
            address emisor,
            uint256 fechaEmision,
            bool revocada
        )
    {
        Credencial storage credencial = credenciales[idCredencial];
        return (
            credencial.hashDestinatario,
            credencial.metadataURI,
            credencial.emisor,
            credencial.fechaEmision,
            credencial.revocada
        );
    }

    /// @notice Indica si existe y sigue vigente una credencial.
    function verificarCredencial(bytes32 idCredencial)
        external
        view
        returns (bool existe, bool vigente)
    {
        existe = credenciales[idCredencial].existe;
        vigente = existe && !credenciales[idCredencial].revocada;
    }

    /// @notice Permite consultar si una direccion puede emitir credenciales.
    function esEmisorAutorizado(address emisor) external view returns (bool) {
        return emisoresAutorizados[emisor];
    }

    /// @notice Devuelve la direccion administradora del contrato.
    function obtenerPropietario() external view returns (address) {
        return owner;
    }
}