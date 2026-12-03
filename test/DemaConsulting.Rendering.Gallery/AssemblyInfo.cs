// <copyright file="AssemblyInfo.cs" company="DemaConsulting">
// Copyright (c) DemaConsulting. All rights reserved.
// </copyright>

namespace DemaConsulting.Rendering.Gallery;

/// <summary>
///     Defines the Sequential test collection. Its test classes read the <c>RENDERING_GALLERY_DIR</c>
///     environment variable and write into the one shared gallery output folder, so they must not run in
///     parallel with each other.
/// </summary>
[CollectionDefinition("Sequential", DisableParallelization = true)]
public sealed class SequentialCollection
{
}
