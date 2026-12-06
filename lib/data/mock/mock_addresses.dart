import '../../core/models/address.dart';

final mockAddresses = <Address>[
  const Address(
    id: 'addr1',
    label: 'Casa',
    fullAddress: 'Rua da Resistência, 45, Polana',
    city: 'Maputo',
    province: 'Maputo Cidade',
    reference: 'Perto da Escola Portuguesa',
    phone: '+258 84 555 1234',
    isDefault: true,
  ),
  const Address(
    id: 'addr2',
    label: 'Trabalho',
    fullAddress: 'Av. 25 de Setembro, 1200, Baixa',
    city: 'Maputo',
    province: 'Maputo Cidade',
    reference: 'Edifício Torres Rani, 3º andar',
    phone: '+258 84 555 5678',
  ),
  const Address(
    id: 'addr3',
    label: 'Família',
    fullAddress: 'Rua do Bagamoyo, 300, Alto Maé',
    city: 'Maputo',
    province: 'Maputo Cidade',
    phone: '+258 84 555 9012',
  ),
];
