// This file is part of mini3, a distribution of the MinIO Design System.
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

import React, { FC, SVGProps } from "react";
import LogoBase from "../LogoBase/LogoBase";
import { LogoBaseProps } from "../LogoBase/LogoBase.types";

// Temporary text logo for mini3: a "storage stack" mark plus the word "mini3".
// "minioSection" takes the brand accent (theme.logoColor) and
// "minioApplicationName" the label colour (switches automatically when inverse).
// Replace the contents of this component once the final logo (SVG) exists.
const Mini3: FC<SVGProps<any> & LogoBaseProps> = ({ inverse }) => {
  return (
    <LogoBase viewBox="0 0 184 54" inverse={inverse} aria-label="mini3">
      <g className="minioSection">
        <path fillRule="evenodd" d="M5 9h28a3 3 0 0 1 3 3v3a3 3 0 0 1 -3 3H5a3 3 0 0 1 -3 -3v-3a3 3 0 0 1 3 -3zM30 11.7a1.8 1.8 0 1 0 0 3.6a1.8 1.8 0 1 0 0 -3.6z" />
        <path fillRule="evenodd" d="M5 22.5h28a3 3 0 0 1 3 3v3a3 3 0 0 1 -3 3H5a3 3 0 0 1 -3 -3v-3a3 3 0 0 1 3 -3zM30 25.2a1.8 1.8 0 1 0 0 3.6a1.8 1.8 0 1 0 0 -3.6z" opacity={0.75} />
        <path fillRule="evenodd" d="M5 36h28a3 3 0 0 1 3 3v3a3 3 0 0 1 -3 3H5a3 3 0 0 1 -3 -3v-3a3 3 0 0 1 3 -3zM30 38.7a1.8 1.8 0 1 0 0 3.6a1.8 1.8 0 1 0 0 -3.6z" opacity={0.5} />
      </g>
      <text
        x="48"
        y="40"
        fontFamily="Inter, 'Segoe UI', Arial, sans-serif"
        fontSize="36"
        fontWeight="700"
        letterSpacing="-0.5"
      >
        <tspan className="minioApplicationName">mini</tspan>
        <tspan className="minioSection">3</tspan>
      </text>
    </LogoBase>
  );
};

export default Mini3;
