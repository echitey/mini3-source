// This file is part of MinIO Design System
// Copyright (c) 2022 MinIO, Inc.
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program.  If not, see <http://www.gnu.org/licenses/>.

import React, { FC } from "react";
import { ApplicationLogoProps } from "./ApplicationLogo.types";
import Operator from "./Logos/Operator/Operator";
import DirectPV from "./Logos/DirectPV/DirectPV";
import KES from "./Logos/KES/KES";
import SUBNET from "./Logos/SUBNET/SUBNET";
import SubnetOPS from "./Logos/SubnetOPS/SubnetOPS";
import Cloud from "./Logos/Cloud/Cloud";
import Releases from "./Logos/Releases/Releases";
import VMBroker from "./Logos/VMBroker/VMBroker";
import Eureka from "./Logos/Eureka/Eureka";
import Mini3 from "./Logos/Mini3/Mini3";

const ApplicationLogo: FC<ApplicationLogoProps> = ({
  applicationName,
  subVariant = "simple",
  inverse,
}) => {
  switch (applicationName) {
    case "console":
      // mini3: every console variant (simple/AGPL/standard/enterprise) shows the mini3 logo.
      return <Mini3 inverse={!!inverse} />;
    case "directpv":
      return <DirectPV inverse={!!inverse} />;
    case "subnet":
      return <SUBNET inverse={!!inverse} />;
    case "kes":
      return <KES inverse={!!inverse} />;
    case "operator":
      return <Operator inverse={!!inverse} />;
    case "subnetops":
      return <SubnetOPS inverse={!!inverse} />;
    case "cloud":
      return <Cloud inverse={!!inverse} />;
    case "releases":
      return <Releases inverse={!!inverse} />;
      break;
    case "vmbroker":
      return <VMBroker inverse={!!inverse} />;
      break;
    case "eureka":
      return <Eureka inverse={!!inverse} />;
      break;
  }
};

export default ApplicationLogo;
